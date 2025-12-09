import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dacn_app/l10n/app_localizations.dart';
import 'package:dacn_app/utils/chat_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:dacn_app/Screens/support_chat_screen.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _controller = TextEditingController();
  late ChatService _chatService;
  final ScrollController _scrollController = ScrollController();
  String? _userId;
  String? _currentConversationId;

  @override
  void initState() {
    super.initState();
    _userId = FirebaseAuth.instance.currentUser?.uid;
    if (_userId != null) {
      _chatService = ChatService(
        userId: _userId!,
        onMessage: (text) {
          _scrollToBottom();
        },
      );
      _startNewChat(); // Auto start new chat on first load if none selected?
      // Or maybe load the most recent one? For now, let's start new or load last.
      // Let's try to load the last one, if not exists, start new.
      _loadLastConversation();
    }
  }

  Future<void> _loadLastConversation() async {
    final snapshot = await FirebaseFirestore.instance
        .collection('users')
        .doc(_userId)
        .collection('conversations')
        .orderBy('updatedAt', descending: true)
        .limit(1)
        .get();

    if (snapshot.docs.isNotEmpty) {
      setState(() {
        _currentConversationId = snapshot.docs.first.id;
      });
    } else {
      _startNewChat();
    }
  }

  Future<void> _startNewChat() async {
    final id = await _chatService.startNewConversation();
    setState(() {
      _currentConversationId = id;
    });
  }

  void _sendMessage([String? text]) {
    final msg = text ?? _controller.text.trim();
    if (msg.isEmpty || _currentConversationId == null) return;

    if (text == null) _controller.clear();
    _scrollToBottom();

    _chatService.processMessage(msg, _currentConversationId!);
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_userId == null) {
      return const Center(child: Text('Vui lòng đăng nhập để sử dụng Chatbox'));
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Trợ lý ảo'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            tooltip: 'Cuộc trò chuyện mới',
            onPressed: _startNewChat,
          ),
          Builder(
            builder: (context) => IconButton(
              icon: const Icon(Icons.history),
              tooltip: 'Lịch sử',
              onPressed: () => Scaffold.of(context).openEndDrawer(),
            ),
          ),
        ],
      ),
      endDrawer: _buildHistoryDrawer(),
      body: Column(
        children: [
          Expanded(
            child: _currentConversationId == null
                ? const Center(child: CircularProgressIndicator())
                : StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance
                        .collection('users')
                        .doc(_userId)
                        .collection('conversations')
                        .doc(_currentConversationId)
                        .collection('messages')
                        .orderBy('timestamp', descending: false)
                        .snapshots(),
                    builder: (context, snapshot) {
                      if (snapshot.hasError) {
                        return Center(child: Text('Lỗi: ${snapshot.error}'));
                      }
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      }

                      final docs = snapshot.data?.docs ?? [];

                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (_scrollController.hasClients) {
                          _scrollController.jumpTo(
                            _scrollController.position.maxScrollExtent,
                          );
                        }
                      });

                      if (docs.isEmpty) {
                        return Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                AppLocalizations.of(context)!.chatWelcome,
                                textAlign: TextAlign.center,
                                style: const TextStyle(color: Colors.grey),
                              ),
                              const SizedBox(height: 20),
                              _buildQuickActions(),
                            ],
                          ),
                        );
                      }

                      return ListView.builder(
                        controller: _scrollController,
                        padding: const EdgeInsets.all(16),
                        itemCount: docs.length,
                        itemBuilder: (context, index) {
                          final data =
                              docs[index].data() as Map<String, dynamic>;
                          final isUser = data['role'] == 'user';
                          final text = data['text'] as String? ?? '';

                          return Align(
                            alignment: isUser
                                ? Alignment.centerRight
                                : Alignment.centerLeft,
                            child: Container(
                              margin: const EdgeInsets.symmetric(vertical: 4),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: isUser
                                    ? Theme.of(context).primaryColor
                                    : Colors.grey[300],
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                text,
                                style: TextStyle(
                                  color: isUser ? Colors.white : Colors.black87,
                                ),
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
          ),
          if (_currentConversationId != null) _buildQuickActions(mini: true),
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    decoration: InputDecoration(
                      hintText: AppLocalizations.of(context)!.chatHint,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(30),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 20,
                      ),
                    ),
                    onSubmitted: (_) => _sendMessage(),
                  ),
                ),
                const SizedBox(width: 8),
                CircleAvatar(
                  backgroundColor: Theme.of(context).primaryColor,
                  child: IconButton(
                    icon: const Icon(Icons.send, color: Colors.white),
                    onPressed: () => _sendMessage(),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHistoryDrawer() {
    return Drawer(
      child: Column(
        children: [
          DrawerHeader(
            decoration: BoxDecoration(color: Theme.of(context).primaryColor),
            child: const Center(
              child: Text(
                'Lịch sử trò chuyện',
                style: TextStyle(color: Colors.white, fontSize: 20),
              ),
            ),
          ),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('users')
                  .doc(_userId)
                  .collection('conversations')
                  .orderBy('updatedAt', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) return const SizedBox();
                final docs = snapshot.data!.docs;
                return ListView.builder(
                  itemCount: docs.length,
                  itemBuilder: (context, index) {
                    final data = docs[index].data() as Map<String, dynamic>;
                    final id = docs[index].id;
                    final lastMsg =
                        data['lastMessage'] ?? 'Cuộc trò chuyện mới';
                    final time = (data['updatedAt'] as Timestamp?)?.toDate();

                    return Dismissible(
                      key: Key(id),
                      direction: DismissDirection.endToStart,
                      background: Container(
                        color: Colors.red,
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.only(right: 20),
                        child: const Icon(Icons.delete, color: Colors.white),
                      ),
                      confirmDismiss: (direction) async {
                        return await showDialog(
                          context: context,
                          builder: (context) => AlertDialog(
                            title: const Text('Xoá lịch sử'),
                            content: const Text(
                              'Bạn có chắc chắn muốn xoá cuộc trò chuyện này?',
                            ),
                            actions: [
                              TextButton(
                                onPressed: () =>
                                    Navigator.of(context).pop(false),
                                child: Text(
                                  AppLocalizations.of(context)!.cancel,
                                ),
                              ),
                              TextButton(
                                onPressed: () =>
                                    Navigator.of(context).pop(true),
                                child: Text(
                                  AppLocalizations.of(context)!.delete,
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                      onDismissed: (direction) {
                        _chatService.deleteConversation(id);
                        if (id == _currentConversationId) {
                          setState(() {
                            _currentConversationId = null;
                          });
                          _startNewChat();
                        }
                      },
                      child: ListTile(
                        title: Text(
                          lastMsg,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontWeight: id == _currentConversationId
                                ? FontWeight.bold
                                : FontWeight.normal,
                          ),
                        ),
                        subtitle: time != null
                            ? Text(DateFormat('dd/MM HH:mm').format(time))
                            : null,
                        selected: id == _currentConversationId,
                        onTap: () {
                          setState(() {
                            _currentConversationId = id;
                          });
                          Navigator.pop(context); // Close drawer
                        },
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActions({bool mini = false}) {
    if (mini) {
      // Show smaller version or nothing if chat is active?
      // Let's show nothing if chat is active to save space, or maybe just "Support"
      return const SizedBox.shrink();
    }
    return Wrap(
      spacing: 8,
      children: [
        ActionChip(
          avatar: const Icon(Icons.category, size: 16),
          label: const Text('Phân loại giao dịch'),
          onPressed: () {
            _controller.text = "Chi 50k vào ";
          },
        ),
        ActionChip(
          avatar: const Icon(Icons.help_outline, size: 16),
          label: const Text('Hỗ trợ'),
          onPressed: () {
            _sendMessage("Hướng dẫn sử dụng");
          },
        ),
        ActionChip(
          avatar: const Icon(Icons.support_agent, size: 16),
          label: const Text('Liên hệ Admin'),
          onPressed: () {
            _createSupportRequest();
          },
        ),
        ActionChip(
          avatar: const Icon(Icons.add_circle_outline, size: 16),
          label: const Text('Tạo danh mục'),
          onPressed: () {
            _controller.text = "Tạo danh mục ";
          },
        ),
      ],
    );
  }

  Future<void> _createSupportRequest() async {
    // Show loading indicator or simple snackbar
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Đang tạo yêu cầu hỗ trợ...')));

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;

      final docRef = await FirebaseFirestore.instance
          .collection('support_requests')
          .add({
            'userId': user.uid,
            'userEmail': user.email,
            'content': 'Yêu cầu hỗ trợ từ Chatbox',
            'timestamp': FieldValue.serverTimestamp(),
            'status': 'pending',
          });

      if (!mounted) return;

      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (context) => SupportChatScreen(requestId: docRef.id),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Lỗi: $e')));
    }
  }
}
