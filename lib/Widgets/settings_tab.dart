// lib/Widgets/settings_tab.dart
import 'package:cloud_firestore/cloud_firestore.dart' hide Transaction;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:dacn_app/utils/theme_notifier.dart';
import 'package:dacn_app/utils/language_notifier.dart';
import 'package:dacn_app/l10n/app_localizations.dart';

// Import các trang
import 'package:dacn_app/Screens/category_management_page.dart';
import 'package:dacn_app/Screens/budget_page.dart';
import 'package:dacn_app/Screens/user_requests_screen.dart';

import 'package:dacn_app/Screens/support_chat_screen.dart';

// Import model để lấy dữ liệu mặc định cho nút khôi phục
import 'package:dacn_app/model/category.dart';
import 'package:dacn_app/services/pin_service.dart';
import 'package:dacn_app/Screens/pin_entry_screen.dart';

class SettingsTab extends StatefulWidget {
  final bool isOffline;
  const SettingsTab({super.key, this.isOffline = false});

  @override
  State<SettingsTab> createState() => _SettingsTabState();
}

class _SettingsTabState extends State<SettingsTab> {
  final _nameController = TextEditingController();
  // Remove final initializers to avoid immediate crash
  FirebaseAuth? _auth;
  FirebaseFirestore? _firestore;

  String? _userId;
  String _email = "Đang tải...";
  bool _isLoading = true;
  final _pinService = PinService();
  bool _isPinSet = false;

  @override
  void initState() {
    super.initState();
    if (!widget.isOffline) {
      _auth = FirebaseAuth.instance;
      _firestore = FirebaseFirestore.instance;
      _loadUserData();
      _checkPinStatus();
    } else {
      _isLoading = false;
      _email = "Offline Mode";
    }
  }

  Future<void> _checkPinStatus() async {
    if (widget.isOffline || _auth == null) return;
    final user = _auth!.currentUser;
    if (user == null) return;
    final isSet = await _pinService.isPinSet(user.uid);
    if (mounted) {
      setState(() {
        _isPinSet = isSet;
      });
    }
  }

  Future<void> _loadUserData() async {
    if (widget.isOffline || _auth == null) return;
    setState(() => _isLoading = true);
    final user = _auth!.currentUser;
    if (user == null) {
      if (mounted) setState(() => _isLoading = false);
      return;
    }
    _userId = user.uid;

    try {
      final doc = await _firestore!.collection('users').doc(_userId).get();

      if (mounted && doc.exists && doc.data() != null) {
        final data = doc.data()!;
        _email = data['email'] ?? user.email ?? 'Không có email';
        _nameController.text = data['displayName'] ?? user.displayName ?? '';
      } else if (mounted) {
        _email = user.email ?? 'Không có email';
      }
    } catch (e) {
      debugPrint("Lỗi tải thông tin người dùng: $e");
      if (mounted) _email = "Lỗi tải dữ liệu";
    }

    if (mounted) setState(() => _isLoading = false);
  }

  Future<void> _saveProfile() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tên hiển thị không được để trống')),
      );
      return;
    }
    try {
      if (widget.isOffline || _auth == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Không thể lưu khi Offline')),
        );
        return;
      }
      final user = _auth!.currentUser;
      if (user == null) return;
      await user.updateDisplayName(name);
      await _firestore!.collection('users').doc(user.uid).set({
        'displayName': name,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context)!.saveSuccess)),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${AppLocalizations.of(context)!.error}: $e')),
      );
    }
  }

  void _onChangePassword() async {
    if (widget.isOffline || _auth == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Chức năng không khả dụng khi Offline')),
      );
      return;
    }
    final user = _auth!.currentUser;
    if (user == null || user.email == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Không tìm thấy email người dùng')),
      );
      return;
    }
    try {
      await _auth!.sendPasswordResetEmail(email: user.email!);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Đã gửi email đổi mật khẩu đến ${user.email!}')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Lỗi gửi email đổi mật khẩu: $e')));
    }
  }

  Future<void> _logout() async {
    try {
      if (!widget.isOffline && _auth != null) {
        await _auth!.signOut();
      }
      // If offline, just navigate to login (which handles sync if back online)
      if (mounted) {
        Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Lỗi đăng xuất: $e')));
    }
  }

  void _onToggleDarkMode(bool value, ThemeNotifier themeNotifier) async {
    await themeNotifier.setDarkMode(value);

    try {
      if (widget.isOffline || _auth == null) return;
      final user = _auth!.currentUser;
      if (user != null) {
        await _firestore!.collection('users').doc(user.uid).set({
          'settings': {'darkMode': value},
          'settingsUpdated': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }
    } catch (e) {
      debugPrint('Lỗi lưu Dark Mode: $e');
    }
  }

  Future<void> _restoreDefaults() async {
    if (_userId == null) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Khôi phục danh mục?'),
        content: const Text(
          'Hành động này sẽ thêm lại các danh mục mặc định (Ăn uống, Đi lại, v.v.) vào tài khoản của bạn. Các danh mục hiện có sẽ không bị ảnh hưởng.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(AppLocalizations.of(context)!.cancel),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(AppLocalizations.of(context)!.ok),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    setState(() => _isLoading = true);

    try {
      if (widget.isOffline || _firestore == null) return;
      final batch = _firestore!.batch();
      final catRef = _firestore!
          .collection('users')
          .doc(_userId)
          .collection('categories');

      availableCategories.forEach((id, category) {
        final doc = catRef.doc(id);
        batch.set(doc, {
          'title': category.title,
          'colorValue': category.color.toARGB32(),
          'iconCodePoint': category.icon.codePoint,
          'iconFontFamily': category.icon.fontFamily,
        }, SetOptions(merge: true));
      });

      await batch.commit();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context)!.restoreSuccess)),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${AppLocalizations.of(context)!.error}: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showLanguageDialog() {
    final languageNotifier = Provider.of<LanguageNotifier>(
      context,
      listen: false,
    );
    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: Text(AppLocalizations.of(context)!.selectLanguage),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildLanguageOption(
                ctx,
                languageNotifier,
                'Tiếng Việt',
                const Locale('vi'),
              ),
              _buildLanguageOption(
                ctx,
                languageNotifier,
                'English',
                const Locale('en'),
              ),
              _buildLanguageOption(
                ctx,
                languageNotifier,
                '日本語',
                const Locale('ja'),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(AppLocalizations.of(context)!.cancel),
            ),
          ],
        );
      },
    );
  }

  Widget _buildLanguageOption(
    BuildContext context,
    LanguageNotifier notifier,
    String label,
    Locale locale,
  ) {
    final isSelected = notifier.locale == locale;
    return ListTile(
      title: Text(label),
      trailing: isSelected ? const Icon(Icons.check, color: Colors.teal) : null,
      onTap: () {
        notifier.setLocale(locale);
        Navigator.pop(context);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    return ListView(
      padding: const EdgeInsets.all(16.0),
      children: [
        _buildSectionTitle(AppLocalizations.of(context)!.personalProfile),
        const SizedBox(height: 8),
        _buildProfileSection(),
        const SizedBox(height: 24),
        _buildSectionTitle(AppLocalizations.of(context)!.appearance),
        _buildAppearanceSection(),
        const SizedBox(height: 24),
        _buildSectionTitle(AppLocalizations.of(context)!.customization),
        _buildCustomizationSection(),
        const SizedBox(height: 24),
        _buildSectionTitle(AppLocalizations.of(context)!.account),
        _buildAccountSection(),
        const SizedBox(height: 24),
        _buildSectionTitle('Bảo mật'),
        _buildSecuritySection(),
        const SizedBox(height: 24),
        _buildSectionTitle('Support & Admin'),
        _buildSupportSection(),
      ],
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title.toUpperCase(),
      style: TextStyle(
        color: Theme.of(context).primaryColor,
        fontWeight: FontWeight.bold,
        fontSize: 14,
      ),
    );
  }

  Widget _buildProfileSection() {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            ListTile(
              leading: const Icon(Icons.email_outlined),
              title: Text(AppLocalizations.of(context)!.email),
              subtitle: Text(_email),
            ),
            const Divider(height: 1),
            TextField(
              controller: _nameController,
              decoration: InputDecoration(
                labelText: AppLocalizations.of(context)!.displayName,
                prefixIcon: const Icon(Icons.person_outline),
                border: InputBorder.none,
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _saveProfile,
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(double.infinity, 45),
                backgroundColor: Theme.of(context).primaryColor,
                foregroundColor: Colors.white,
              ),
              child: Text(AppLocalizations.of(context)!.saveProfile),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAppearanceSection() {
    final themeNotifier = Provider.of<ThemeNotifier>(context);
    final isDark = themeNotifier.isDark;

    return Card(
      elevation: 2,
      child: SwitchListTile(
        title: Text(AppLocalizations.of(context)!.darkMode),
        subtitle: Text(
          isDark
              ? AppLocalizations.of(context)!.on
              : AppLocalizations.of(context)!.off,
        ),
        secondary: Icon(
          isDark ? Icons.dark_mode_outlined : Icons.light_mode_outlined,
        ),
        value: isDark,
        onChanged: (value) => _onToggleDarkMode(value, themeNotifier),
      ),
    );
  }

  Widget _buildCustomizationSection() {
    return Card(
      elevation: 2,
      child: Column(
        children: [
          ListTile(
            leading: const Icon(Icons.category_outlined),
            title: Text(AppLocalizations.of(context)!.categoryManagement),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (ctx) => const CategoryManagementPage(),
                ),
              );
            },
          ),
          const Divider(height: 1),

          ListTile(
            leading: const Icon(Icons.pie_chart_outline, color: Colors.blue),
            title: Text(AppLocalizations.of(context)!.budgetSetup),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              Navigator.of(
                context,
              ).push(MaterialPageRoute(builder: (ctx) => const BudgetPage()));
            },
          ),

          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.language, color: Colors.purple),
            title: Text(AppLocalizations.of(context)!.language),
            trailing: const Icon(Icons.chevron_right),
            onTap: _showLanguageDialog,
          ),

          const Divider(height: 1),
          ListTile(
            leading: const Icon(
              Icons.restore_page_outlined,
              color: Colors.orange,
            ),
            title: Text(AppLocalizations.of(context)!.restoreDefaults),
            onTap: _restoreDefaults,
          ),
        ],
      ),
    );
  }

  Widget _buildAccountSection() {
    return Card(
      elevation: 2,
      child: Column(
        children: [
          ListTile(
            leading: const Icon(Icons.lock_outline),
            title: Text(AppLocalizations.of(context)!.changePassword),
            trailing: const Icon(Icons.chevron_right),
            onTap: _onChangePassword,
          ),
          const Divider(height: 1),
          ListTile(
            leading: Icon(Icons.logout, color: Colors.red.shade700),
            title: Text(
              AppLocalizations.of(context)!.logout,
              style: TextStyle(color: Colors.red.shade700),
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: _logout,
          ),
        ],
      ),
    );
  }

  Widget _buildSupportSection() {
    return Card(
      elevation: 2,
      child: Column(
        children: [
          ListTile(
            leading: const Icon(Icons.support_agent, color: Colors.green),
            title: Text(AppLocalizations.of(context)!.sendSupport),
            trailing: const Icon(Icons.chevron_right),
            onTap: _createSupportRequest,
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.history, color: Colors.blueGrey),
            title: const Text('Lịch sử hỗ trợ'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (ctx) => const UserRequestsScreen()),
              );
            },
          ),
        ],
      ),
    );
  }

  Future<void> _createSupportRequest() async {
    setState(() => _isLoading = true);
    try {
      if (widget.isOffline || _auth == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Cần kết nối mạng để gửi hỗ trợ')),
        );
        return;
      }
      final user = _auth!.currentUser;
      if (user == null) return;

      final docRef = await _firestore!.collection('support_requests').add({
        'userId': user.uid,
        'userEmail': user.email,
        'content': 'Yêu cầu hỗ trợ mới',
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
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Widget _buildSecuritySection() {
    return Card(
      elevation: 2,
      child: Column(
        children: [
          SwitchListTile(
            title: const Text('Sử dụng mã PIN ứng dụng'),
            subtitle: Text(_isPinSet ? 'Đang bật' : 'Đang tắt'),
            value: _isPinSet,
            onChanged: (value) {
              if (value) {
                // Setup PIN
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => PinEntryScreen(
                      mode: PinMode.setup,
                      onSuccess: _checkPinStatus,
                    ),
                  ),
                );
              } else {
                // Remove PIN
                _removePin();
              }
            },
            secondary: const Icon(
              Icons.lock_clock_outlined,
              color: Colors.teal,
            ),
          ),
          if (_isPinSet) ...[
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.edit_outlined),
              title: const Text('Đổi mã PIN'),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => PinEntryScreen(
                      mode: PinMode.setup, // Re-setup effectively changes it
                      onSuccess: _checkPinStatus,
                    ),
                  ),
                );
              },
              trailing: const Icon(Icons.chevron_right),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _removePin() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Tắt mã PIN?'),
        content: const Text(
          'Bạn có chắc chắn muốn tắt tính năng đăng nhập bằng mã PIN không?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(AppLocalizations.of(context)!.cancel),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(AppLocalizations.of(context)!.ok),
          ),
        ],
      ),
    );

    if (confirm == true) {
      if (widget.isOffline || _auth == null) return;
      final user = _auth!.currentUser;
      if (user != null) {
        await _pinService.removePin(user.uid);
        await _checkPinStatus();
      }
    }
  }
}
