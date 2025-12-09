import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class SupportChatScreen extends StatefulWidget {
  final String requestId;
  final bool isAdmin;

  const SupportChatScreen({
    super.key,
    required this.requestId,
    this.isAdmin = false,
  });

  @override
  State<SupportChatScreen> createState() => _SupportChatScreenState();
}

class _SupportChatScreenState extends State<SupportChatScreen> {
  final _messageController = TextEditingController();
  final _scrollController = ScrollController();
  bool _isSending = false;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('support_requests')
          .doc(widget.requestId)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final requestData = snapshot.data!.data() as Map<String, dynamic>?;
        if (requestData == null) {
          return const Scaffold(
            body: Center(child: Text('Error loading chat')),
          );
        }

        final status = requestData['status'] ?? 'pending';
        final isClosed = status == 'closed';

        return Scaffold(
          appBar: AppBar(
            title: const Text('Hỗ trợ trực tuyến'),
            actions: [
              if (widget.isAdmin && !isClosed)
                IconButton(
                  icon: const Icon(Icons.check_circle_outline),
                  tooltip: 'Đóng yêu cầu',
                  onPressed: () => _closeRequest(context),
                ),
            ],
          ),
          body: Column(
            children: [
              if (isClosed)
                Container(
                  width: double.infinity,
                  color: Colors.grey[300],
                  padding: const EdgeInsets.all(8),
                  child: const Text(
                    'Yêu cầu này đã được đóng.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              Expanded(
                child: StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('support_requests')
                      .doc(widget.requestId)
                      .collection('messages')
                      .orderBy('timestamp', descending: true)
                      .snapshots(),
                  builder: (context, msgSnapshot) {
                    if (!msgSnapshot.hasData) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    final docs = msgSnapshot.data!.docs;

                    return ListView.builder(
                      reverse: true,
                      controller: _scrollController,
                      itemCount: docs.length,
                      itemBuilder: (context, index) {
                        final data = docs[index].data() as Map<String, dynamic>;
                        final text = data['text'] ?? '';
                        final senderId = data['senderId'];
                        final timestamp = (data['timestamp'] as Timestamp?)
                            ?.toDate();
                        final isMe = widget.isAdmin
                            ? senderId == 'admin'
                            : senderId ==
                                  FirebaseAuth.instance.currentUser?.uid;

                        return Align(
                          alignment: isMe
                              ? Alignment.centerRight
                              : Alignment.centerLeft,
                          child: Container(
                            margin: const EdgeInsets.symmetric(
                              vertical: 4,
                              horizontal: 8,
                            ),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: isMe ? Colors.teal : Colors.grey[300],
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  text,
                                  style: TextStyle(
                                    color: isMe ? Colors.white : Colors.black,
                                  ),
                                ),
                                if (timestamp != null)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 4),
                                    child: Text(
                                      DateFormat('HH:mm').format(timestamp),
                                      style: TextStyle(
                                        fontSize: 10,
                                        color: isMe
                                            ? Colors.white70
                                            : Colors.black54,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
              if (!isClosed)
                Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _messageController,
                          decoration: const InputDecoration(
                            hintText: 'Nhập tin nhắn...',
                            border: OutlineInputBorder(),
                          ),
                          onSubmitted: (_) => _sendMessage(),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        icon: _isSending
                            ? const SizedBox(
                                width: 24,
                                height: 24,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.send, color: Colors.teal),
                        onPressed: _isSending ? null : _sendMessage,
                      ),
                    ],
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _sendMessage() async {
    final text = _messageController.text.trim();
    if (text.isEmpty) return;

    setState(() => _isSending = true);

    try {
      final senderId = widget.isAdmin
          ? 'admin'
          : FirebaseAuth.instance.currentUser?.uid;

      await FirebaseFirestore.instance
          .collection('support_requests')
          .doc(widget.requestId)
          .collection('messages')
          .add({
            'text': text,
            'senderId': senderId,
            'timestamp': FieldValue.serverTimestamp(),
          });

      // Update status if it was pending
      if (widget.isAdmin) {
        await FirebaseFirestore.instance
            .collection('support_requests')
            .doc(widget.requestId)
            .update({'status': 'responded'});

        // Send notification to user
        final requestDoc = await FirebaseFirestore.instance
            .collection('support_requests')
            .doc(widget.requestId)
            .get();

        final userId = requestDoc.data()?['userId'];
        if (userId != null) {
          await FirebaseFirestore.instance
              .collection('users')
              .doc(userId)
              .collection('notifications')
              .add({
                'title': 'Phản hồi hỗ trợ',
                'message': 'Admin đã trả lời yêu cầu hỗ trợ của bạn: "$text"',
                'timestamp': FieldValue.serverTimestamp(),
                'isRead': false,
                'type': 'support_reply',
                'requestId': widget.requestId,
              });
        }
      }

      _messageController.clear();
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Lỗi gửi tin nhắn: $e')));
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  Future<void> _closeRequest(BuildContext context) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Đóng yêu cầu'),
        content: const Text(
          'Bạn có chắc chắn muốn đóng yêu cầu này? Người dùng sẽ không thể gửi thêm tin nhắn.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Hủy'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Đóng'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await FirebaseFirestore.instance
          .collection('support_requests')
          .doc(widget.requestId)
          .update({'status': 'closed'});
    }
  }
}
