import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../config.dart';
import '../theme.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _phone = TextEditingController(text: '+91');
  final _otp = TextEditingController();
  String? _verificationId;
  int? _resendToken;
  bool _busy = false;
  String? _message;

  @override
  void dispose() {
    _phone.dispose();
    _otp.dispose();
    super.dispose();
  }

  // Short Hinglish reason for a known Firebase error code.
  String _friendlyText(FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-phone-number':
        return 'Number check karein. Country code ke saath sahi number likhein.';
      case 'too-many-requests':
        return 'Bahut koshish ho gayi. Kuch der baad dobara koshish karein.';
      case 'quota-exceeded':
        return 'Aaj ki OTP limit poori ho gayi hai. Kal dobara koshish karein.';
      default:
        return 'OTP nahi bheja ja saka. Number check karein, aur thodi der baad dobara koshish karein.';
    }
  }

  // Second line shown under every error, so the member can send a screenshot.
  String _codeLine(Object e) {
    if (e is FirebaseAuthException) {
      final detail = e.message == null ? '' : ' | ${e.message}';
      return 'Code: ${e.code}$detail';
    }
    return 'Code: ${e.runtimeType} | $e';
  }

  Future<void> _sendOtp() async {
    final number = _phone.text.replaceAll(' ', '');
    if (!RegExp(r'^\+\d{10,15}$').hasMatch(number)) {
      setState(() => _message = 'Number country code ke saath likhein, jaise +919876543210');
      return;
    }
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      await FirebaseAuth.instance.verifyPhoneNumber(
        phoneNumber: number,
        forceResendingToken: _resendToken,
        verificationCompleted: (credential) async {
          // Some phones read the SMS automatically.
          try {
            await FirebaseAuth.instance.signInWithCredential(credential);
          } catch (e) {
            debugPrint('auto sign-in failed: $e');
          }
          if (mounted) setState(() => _busy = false);
        },
        verificationFailed: (e) {
          debugPrint('verificationFailed: ${e.code}');
          if (mounted) {
            setState(() {
              _busy = false;
              _message = '${_friendlyText(e)}\n${_codeLine(e)}';
            });
          }
        },
        codeSent: (verificationId, resendToken) {
          if (mounted) {
            setState(() {
              _verificationId = verificationId;
              _resendToken = resendToken;
              _busy = false;
              _message = 'OTP bhej diya gaya hai. SMS dekhein.';
            });
          }
        },
        codeAutoRetrievalTimeout: (verificationId) {
          _verificationId = verificationId;
        },
      );
    } catch (e) {
      debugPrint('verifyPhoneNumber error: $e');
      if (mounted) {
        setState(() {
          _busy = false;
          final reason = e is FirebaseAuthException
              ? _friendlyText(e)
              : 'Abhi OTP bhejne me dikkat hai. Thodi der baad koshish karein.';
          _message = '$reason\n${_codeLine(e)}';
        });
      }
    }
  }

  Future<void> _verifyOtp() async {
    final id = _verificationId;
    final code = _otp.text.trim();
    if (id == null) return;
    if (code.length < 6) {
      setState(() => _message = '6 digit ka OTP likhein.');
      return;
    }
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      await FirebaseAuth.instance.signInWithCredential(
        PhoneAuthProvider.credential(verificationId: id, smsCode: code),
      );
    } catch (e) {
      debugPrint('OTP sign-in failed: $e');
      if (mounted) {
        setState(() => _message =
            'OTP galat hai ya expire ho gaya. Dobara OTP bhejein.\n${_codeLine(e)}');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final codeSent = _verificationId != null;
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const SizedBox(height: 24),
            const Center(child: BrandAvatar(icon: Icons.campaign, radius: 40)),
            const SizedBox(height: 16),
            Text(
              appTitle,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            const Text(
              'Apna mobile number likh kar login karein',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 28),
            TextField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              enabled: !_busy && !codeSent,
              decoration: const InputDecoration(
                labelText: 'Mobile number (country code ke saath)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            if (!codeSent)
              FilledButton(
                onPressed: _busy ? null : _sendOtp,
                child: Text(_busy ? 'Rukiye...' : 'OTP bhejein'),
              ),
            if (codeSent) ...[
              TextField(
                controller: _otp,
                keyboardType: TextInputType.number,
                maxLength: 6,
                decoration: const InputDecoration(
                  labelText: 'OTP (6 digit)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 8),
              FilledButton(
                onPressed: _busy ? null : _verifyOtp,
                child: Text(_busy ? 'Rukiye...' : 'Login karein'),
              ),
              TextButton(
                onPressed: _busy ? null : _sendOtp,
                child: const Text('OTP dobara bhejein'),
              ),
            ],
            if (_message != null) ...[
              const SizedBox(height: 12),
              Text(_message!, textAlign: TextAlign.center),
            ],
          ],
        ),
      ),
    );
  }
}
