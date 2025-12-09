import 'package:dacn_app/Screens/main_screen.dart';
import 'package:dacn_app/Screens/pin_entry_screen.dart';
import 'package:dacn_app/services/pin_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class AuthWrapper extends StatefulWidget {
  const AuthWrapper({super.key});

  @override
  State<AuthWrapper> createState() => _AuthWrapperState();
}

class _AuthWrapperState extends State<AuthWrapper> {
  bool _isLoading = true;
  bool _isPinRequired = false;
  bool _isPinVerified = false;

  @override
  void initState() {
    super.initState();
    _checkPinStatus();
  }

  Future<void> _checkPinStatus() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      final isPinSet = await PinService().isPinSet(user.uid);
      if (mounted) {
        setState(() {
          _isPinRequired = isPinSet;
          _isLoading = false;
        });
      }
    } else {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    // If PIN is set and not yet verified, show PIN screen
    if (_isPinRequired && !_isPinVerified) {
      return PinEntryScreen(
        mode: PinMode.verify,
        onSuccess: () {
          setState(() {
            _isPinVerified = true;
          });
        },
      );
    }

    // Otherwise show MainScreen
    return const MainScreen();
  }
}
