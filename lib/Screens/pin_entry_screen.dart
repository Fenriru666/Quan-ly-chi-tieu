import 'package:flutter/material.dart';
import 'package:dacn_app/services/pin_service.dart';
import 'package:firebase_auth/firebase_auth.dart';

enum PinMode { verify, setup, confirm }

class PinEntryScreen extends StatefulWidget {
  final PinMode mode;
  final VoidCallback? onSuccess;
  final VoidCallback? onCancel;

  const PinEntryScreen({
    super.key,
    required this.mode,
    this.onSuccess,
    this.onCancel,
  });

  @override
  State<PinEntryScreen> createState() => _PinEntryScreenState();
}

class _PinEntryScreenState extends State<PinEntryScreen> {
  final PinService _pinService = PinService();
  String _currentPin = '';
  String _title = '';
  String _message = '';

  @override
  void initState() {
    super.initState();
    _updateUI();
  }

  void _updateUI() {
    setState(() {
      switch (widget.mode) {
        case PinMode.verify:
          _title = 'Nhập mã PIN';
          _message = 'Vui lòng nhập mã PIN để tiếp tục';
          break;
        case PinMode.setup:
          _title = 'Tạo mã PIN mới';
          _message = 'Nhập 4 chữ số cho mã PIN của bạn';
          break;
        case PinMode.confirm:
          _title = 'Xác nhận mã PIN';
          _message = 'Nhập lại mã PIN để xác nhận';
          break;
      }
    });
  }

  void _onNumberPress(String number) {
    if (_currentPin.length < 4) {
      setState(() {
        _currentPin += number;
      });
      if (_currentPin.length == 4) {
        _handlePinComplete();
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

  Future<void> _handlePinComplete() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    final userId = user.uid;

    switch (widget.mode) {
      case PinMode.verify:
        final isValid = await _pinService.verifyPin(userId, _currentPin);
        if (!mounted) return;
        if (isValid) {
          if (widget.onSuccess != null) {
            widget.onSuccess!();
          } else {
            Navigator.pop(context, true);
          }
        } else {
          _showError('Mã PIN không đúng');
          setState(() {
            _currentPin = '';
          });
        }
        break;

      case PinMode.setup:
        // Move to confirm mode
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => _ConfirmPinScreen(
              firstPin: _currentPin,
              onSuccess: widget.onSuccess,
            ),
          ),
        );
        break;

      case PinMode.confirm:
        // handled in _ConfirmPinScreen usually, but if used directly:
        break;
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        duration: const Duration(seconds: 1),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          _title,
          style: TextStyle(
            color: Theme.of(context).brightness == Brightness.dark
                ? Colors.white
                : Colors.black,
          ),
        ),
        centerTitle: true,
        leading: widget.onCancel != null
            ? IconButton(
                icon: const Icon(Icons.close),
                onPressed: widget.onCancel,
              )
            : null,
      ),
      body: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (widget.mode == PinMode.verify) ...[
            const Icon(Icons.account_circle, size: 64, color: Colors.teal),
            const SizedBox(height: 16),
            Text(
              FirebaseAuth.instance.currentUser?.email ??
                  FirebaseAuth.instance.currentUser?.displayName ??
                  '',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Theme.of(context).brightness == Brightness.dark
                    ? Colors.white
                    : Colors.black87,
              ),
            ),
            const SizedBox(height: 8),
          ],
          Text(
            _message,
            style: TextStyle(
              fontSize: 16,
              color: Theme.of(context).brightness == Brightness.dark
                  ? Colors.white
                  : Colors.black87,
            ),
          ),
          const SizedBox(height: 40),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(4, (index) {
              return Container(
                margin: const EdgeInsets.symmetric(horizontal: 10),
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: index < _currentPin.length
                      ? Theme.of(context).primaryColor
                      : Colors.grey.shade300,
                ),
              );
            }),
          ),
          const SizedBox(height: 60),
          _buildKeypad(),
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
            const SizedBox(width: 80, height: 80), // Empty space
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
          color: isDark ? Colors.grey.shade800 : Colors.grey.shade200,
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

class _ConfirmPinScreen extends StatefulWidget {
  final String firstPin;
  final VoidCallback? onSuccess;

  const _ConfirmPinScreen({required this.firstPin, this.onSuccess});

  @override
  State<_ConfirmPinScreen> createState() => _ConfirmPinScreenState();
}

class _ConfirmPinScreenState extends State<_ConfirmPinScreen> {
  final PinService _pinService = PinService();
  String _currentPin = '';

  void _onNumberPress(String number) {
    if (_currentPin.length < 4) {
      setState(() {
        _currentPin += number;
      });
      if (_currentPin.length == 4) {
        _handlePinComplete();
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

  Future<void> _handlePinComplete() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    final userId = user.uid;

    if (_currentPin == widget.firstPin) {
      await _pinService.setPin(userId, _currentPin);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Đã thiết lập mã PIN thành công')),
        );
        if (widget.onSuccess != null) {
          widget.onSuccess!();
        }
        // Close confirm screen (which replaced setup screen)
        Navigator.of(context).pop();
      }
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Mã PIN không khớp. Vui lòng thử lại.'),
            backgroundColor: Colors.red,
          ),
        );
        setState(() {
          _currentPin = '';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Xác nhận mã PIN'), centerTitle: true),
      body: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text(
            'Nhập lại mã PIN để xác nhận',
            style: TextStyle(fontSize: 16),
          ),
          const SizedBox(height: 40),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(4, (index) {
              return Container(
                margin: const EdgeInsets.symmetric(horizontal: 10),
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: index < _currentPin.length
                      ? Theme.of(context).primaryColor
                      : Colors.grey.shade300,
                ),
              );
            }),
          ),
          const SizedBox(height: 60),
          _buildKeypad(),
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
          color: isDark ? Colors.grey.shade800 : Colors.grey.shade200,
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
