import 'package:flutter/material.dart';
import 'package:local_auth/local_auth.dart';
import 'package:flutter/services.dart';
import 'package:dacn_app/services/pin_service.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AuthBottomSheet extends StatefulWidget {
  const AuthBottomSheet({super.key});

  @override
  State<AuthBottomSheet> createState() => _AuthBottomSheetState();
}

class _AuthBottomSheetState extends State<AuthBottomSheet> {
  final LocalAuthentication auth = LocalAuthentication();
  final _pinService = PinService();
  final _userId = FirebaseAuth.instance.currentUser?.uid;

  bool _isAuthenticating = false;
  String _statusMessage = 'Vui lòng xác thực';
  bool _isPinSet = false;
  bool _showPinPad = false;
  String _currentPin = '';

  @override
  void dispose() {
    auth.stopAuthentication();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _checkPinAndAuthenticate();
  }

  Future<void> _checkPinAndAuthenticate() async {
    // Wait a bit to ensure UI is ready
    await Future.delayed(const Duration(milliseconds: 300));

    final userId = _userId;
    if (userId == null) return;

    final isSet = await _pinService.isPinSet(userId);
    if (mounted) {
      setState(() {
        _isPinSet = isSet;
        // If PIN is set, show PIN pad immediately as requested
        if (isSet) {
          _showPinPad = true;
          _statusMessage = 'Nhập mã PIN ứng dụng';
        } else {
          // Only auto-trigger biometric if PIN is NOT set
          _authenticate();
        }
      });
    }
  }

  Future<void> _authenticate() async {
    if (_isAuthenticating) return;

    bool authenticated = false;
    try {
      setState(() {
        _isAuthenticating = true;
        _statusMessage = 'Đang xác thực...';
      });
      authenticated = await auth.authenticate(
        localizedReason: 'Vui lòng xác thực để truy cập ứng dụng',
      );
      setState(() {
        _isAuthenticating = false;
      });
    } on PlatformException catch (e) {
      debugPrint(e.toString());
      if (mounted) {
        setState(() {
          _isAuthenticating = false;
          if (e.code == 'authInProgress') {
            // Ignore or retry silently
          } else {
            _statusMessage = 'Lỗi: ${e.message}';
          }
        });
      }
      return;
    }

    if (!mounted) return;

    if (authenticated) {
      Navigator.of(context).pop(true);
    } else {
      setState(() {
        _statusMessage = 'Xác thực thất bại';
      });
    }
  }

  void _onNumberPress(String number) {
    if (_currentPin.length < 4) {
      setState(() {
        _currentPin += number;
      });
      if (_currentPin.length == 4) {
        _verifyPin();
      }
    }
  }

  void _onDeletePress() {
    if (_currentPin.isNotEmpty) {
      setState(() {
        _currentPin = _currentPin.substring(0, _currentPin.length - 1);
      });
    }
  }

  Future<void> _verifyPin() async {
    final userId = _userId;
    if (userId == null) return;

    final isValid = await _pinService.verifyPin(userId, _currentPin);
    if (!mounted) return;

    if (isValid) {
      Navigator.of(context).pop(true);
    } else {
      setState(() {
        _currentPin = '';
        _statusMessage = 'Mã PIN không đúng';
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Mã PIN không đúng'),
          backgroundColor: Colors.red,
          duration: Duration(seconds: 1),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24.0),
      width: double.infinity,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 40,
            height: 4,
            margin: const EdgeInsets.only(bottom: 20),
            decoration: BoxDecoration(
              color: Colors.grey[300],
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          if (!_showPinPad) ...[
            const Icon(Icons.lock_outline, size: 64, color: Colors.teal),
            const SizedBox(height: 16),
            const Text(
              'Yêu cầu xác thực',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              _statusMessage,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 24),
            if (_isAuthenticating)
              const CircularProgressIndicator()
            else ...[
              ElevatedButton.icon(
                onPressed: _authenticate,
                icon: const Icon(Icons.fingerprint),
                label: const Text('Mở khoá bằng vân tay'),
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 50),
                ),
              ),
              if (_isPinSet) ...[
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () {
                    setState(() {
                      _showPinPad = true;
                      _statusMessage = 'Nhập mã PIN ứng dụng';
                    });
                  },
                  icon: const Icon(Icons.lock_clock),
                  label: const Text('Dùng mã PIN ứng dụng'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(double.infinity, 50),
                  ),
                ),
              ],
              const SizedBox(height: 12),
              TextButton(
                onPressed: () {
                  Navigator.of(context).pop(false);
                },
                child: const Text('Đăng nhập bằng mật khẩu'),
              ),
            ],
          ] else ...[
            // PIN Pad UI
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  icon: const Icon(Icons.fingerprint, color: Colors.teal),
                  onPressed: _authenticate,
                  tooltip: 'Sử dụng vân tay',
                ),
                const Text(
                  'Nhập mã PIN ứng dụng',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(width: 48), // Balance
              ],
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(4, (index) {
                return Container(
                  margin: const EdgeInsets.symmetric(horizontal: 10),
                  width: 16,
                  height: 16,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: index < _currentPin.length
                        ? Colors.teal
                        : Colors.grey.shade300,
                  ),
                );
              }),
            ),
            const SizedBox(height: 30),
            _buildKeypad(),
            const SizedBox(height: 20),
            TextButton(
              onPressed: () {
                Navigator.of(context).pop(false);
              },
              child: const Text(
                'Huỷ',
                style: TextStyle(color: Colors.red, fontSize: 16),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildKeypad() {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [_buildKey('1'), _buildKey('2'), _buildKey('3')],
        ),
        const SizedBox(height: 20),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [_buildKey('4'), _buildKey('5'), _buildKey('6')],
        ),
        const SizedBox(height: 20),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [_buildKey('7'), _buildKey('8'), _buildKey('9')],
        ),
        const SizedBox(height: 20),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            const SizedBox(width: 80, height: 80),
            _buildKey('0'),
            _buildDeleteKey(),
          ],
        ),
      ],
    );
  }

  Widget _buildKey(String number) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return InkWell(
      onTap: () => _onNumberPress(number),
      borderRadius: BorderRadius.circular(40),
      child: Container(
        width: 80,
        height: 80,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: isDark ? Colors.grey.shade800 : Colors.grey.shade100,
        ),
        child: Text(
          number,
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: isDark ? Colors.white : Colors.black,
          ),
        ),
      ),
    );
  }

  Widget _buildDeleteKey() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return InkWell(
      onTap: _onDeletePress,
      borderRadius: BorderRadius.circular(40),
      child: Container(
        width: 80,
        height: 80,
        alignment: Alignment.center,
        child: Icon(
          Icons.backspace_outlined,
          size: 28,
          color: isDark ? Colors.white : Colors.black,
        ),
      ),
    );
  }
}
