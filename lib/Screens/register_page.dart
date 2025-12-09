// lib/Screens/register_page.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

// Import model Category và dữ liệu mặc định
import 'package:dacn_app/model/category.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _auth = FirebaseAuth.instance;
  final _firestore = FirebaseFirestore.instance;
  String? _errorMessage;
  bool _isLoading = false;

  // Hàm tạo danh mục mặc định
  Future<void> _createDefaultCategories(String userId) async {
    final categoryCollection =
        _firestore.collection('users').doc(userId).collection('categories');
    final defaultCategories = availableCategories;
    final batch = _firestore.batch();

    defaultCategories.forEach((id, category) {
      final docRef = categoryCollection.doc(id);
      batch.set(docRef, {
        'id': category.id,
        'title': category.title,
        'colorValue': category.color.value,
        'iconCodePoint': category.icon.codePoint,
        'iconFontFamily': category.icon.fontFamily,
      });
    });

    try {
      await batch.commit();
      debugPrint("Đã tạo danh mục mặc định cho user $userId");
    } catch (e) {
      debugPrint("Lỗi khi tạo danh mục mặc định: $e");
    }
  }

  Future<void> _register() async {
    setState(() {
      _errorMessage = null;
      _isLoading = true;
    });

    try {
      final userCredential = await _auth.createUserWithEmailAndPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text.trim(),
      );

      final user = userCredential.user;

      if (user != null) {
        // 1. Tạo hồ sơ người dùng
        // Dùng await để đảm bảo hồ sơ được tạo xong
        await _firestore
            .collection('users')
            .doc(user.uid)
            .set({
              'email': user.email,
              'displayName': '',
              'createdAt': Timestamp.now(),
            });

        // 2. Tạo danh mục mặc định
        // CẬP NHẬT: Thêm 'await' để chờ tạo xong danh mục trước khi vào trang chủ
        // Điều này giúp tránh lỗi hiển thị danh mục trống ở màn hình chính
        await _createDefaultCategories(user.uid);
      }

      if (mounted) {
        setState(() => _isLoading = false);

        // CẬP NHẬT: Thay vì pop (quay lại), ta đẩy thẳng vào trang Home
        // (route) => false: Xóa hết lịch sử các trang trước đó (Login, Register)
        Navigator.pushNamedAndRemoveUntil(context, '/home', (route) => false);

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Đăng ký thành công! Chào mừng bạn.')),
        );
      }
    } on FirebaseAuthException catch (e) {
      String message;
      if (e.code == 'weak-password') {
        message = 'Mật khẩu quá yếu (phải có ít nhất 6 ký tự).';
      } else if (e.code == 'email-already-in-use') {
        message = 'Email này đã được sử dụng.';
      } else if (e.code == 'invalid-email') {
        message = 'Định dạng Email không hợp lệ.';
      } else {
        message = 'Lỗi đăng ký: ${e.message}';
      }

      setState(() {
        _errorMessage = message;
        _isLoading = false;
      });
    } catch (e) {
      // Bắt các lỗi khác (ví dụ lỗi mạng khi tạo Firestore)
      setState(() {
        _errorMessage = 'Đã xảy ra lỗi không mong muốn: $e';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Thêm nút back trên AppBar để người dùng có thể quay lại Login nếu muốn
      appBar: AppBar(
        title: const Text("Đăng Ký"),
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: Theme.of(context).primaryColor,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Center(
          child: SingleChildScrollView( // Thêm Scroll để tránh lỗi bàn phím che
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                if (_errorMessage != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12.0),
                    child: Text(
                      _errorMessage!,
                      style: const TextStyle(color: Colors.red),
                      textAlign: TextAlign.center,
                    ),
                  ),
                TextField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'Email',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.email),
                  ),
                ),
                const SizedBox(height: 16.0),
                TextField(
                  controller: _passwordController,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Mật khẩu (ít nhất 6 ký tự)',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.lock_open),
                  ),
                ),
                const SizedBox(height: 24.0),
                _isLoading
                    ? const CircularProgressIndicator()
                    : ElevatedButton(
                        onPressed: _register,
                        style: ElevatedButton.styleFrom(
                          minimumSize: const Size(double.infinity, 50),
                        ),
                        child:
                            const Text('Đăng Ký Ngay', style: TextStyle(fontSize: 18)),
                      ),
                const SizedBox(height: 12.0),
                TextButton(
                  onPressed: () {
                    Navigator.pop(context);
                  },
                  child: const Text('Đã có tài khoản? Đăng nhập'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}