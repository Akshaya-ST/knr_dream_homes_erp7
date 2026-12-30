import 'package:flutter/material.dart';

import '../../data/app_state.dart';
import '../widgets/common.dart';

class EmployeeLoginScreen extends StatefulWidget {
  const EmployeeLoginScreen({super.key});

  @override
  State<EmployeeLoginScreen> createState() => _EmployeeLoginScreenState();
}

class _EmployeeLoginScreenState extends State<EmployeeLoginScreen> {
  final _id = TextEditingController(text: 'md');
  final _pw = TextEditingController(text: 'Md@12345');
  final _otp = TextEditingController();
  String? _error;
  bool _otpStep = false;
  bool _obscure = true;

  @override
  void dispose() {
    _id.dispose();
    _pw.dispose();
    _otp.dispose();
    super.dispose();
  }

  Future<void> _submitPassword() async {
    setState(() => _error = null);
    final err =
        await appState.loginRemote(_id.text, _pw.text, clientPortal: false);
    if (!mounted) return;
    if (err != null) {
      setState(() => _error = err);
      return;
    }
    if (appState.awaitingOtp) {
      setState(() => _otpStep = true);
      return;
    }
    Navigator.of(context).popUntil((r) => r.isFirst);
  }

  Future<void> _submitOtp() async {
    setState(() => _error = null);
    final err = await appState.verifyOtpRemote(_otp.text);
    if (!mounted) return;
    if (err != null) {
      setState(() => _error = err);
      return;
    }
    Navigator.of(context).popUntil((r) => r.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: KnrHeader(
        title: _otpStep ? 'OTP Verification' : 'Employee Login',
      ),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Icon(
            _otpStep ? Icons.mark_email_read_outlined : Icons.badge_outlined,
            size: 56,
            color: const Color(0xFF0F4E91),
          ),
          const SizedBox(height: 12),
          Text(
            _otpStep ? 'Enter development OTP' : 'KNR Employee Portal',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          if (_otpStep) ...[
            Text(
              'For this development build, use the fixed demo OTP: 123456. Email OTP delivery is disabled.',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12, color: Colors.black54),
            ),
            const SizedBox(height: 6),
          ],
          const SizedBox(height: 14),
          if (!_otpStep) ...[
            TextField(
              controller: _id,
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.badge_outlined),
                labelText: 'Employee ID / Username / Mobile',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _pw,
              obscureText: _obscure,
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.lock_outline),
                labelText: 'Password',
                suffixIcon: IconButton(
                  icon: Icon(_obscure
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined),
                  onPressed: () => setState(() => _obscure = !_obscure),
                ),
              ),
            ),
          ] else ...[
            TextField(
              controller: _otp,
              keyboardType: TextInputType.number,
              maxLength: 6,
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.pin_outlined),
                labelText: '6-digit OTP',
                helperText: 'Development demo OTP: 123456',
              ),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () async {
                  final err = await appState.resendOtpRemote();
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(err ??
                          'Demo OTP remains 123456. No email is sent in this development build.'),
                    ),
                  );
                },
                child: const Text('Resend OTP'),
              ),
            ),
          ],
          if (_error != null) ...[
            const SizedBox(height: 6),
            Text(_error!, style: const TextStyle(color: Colors.red)),
          ],
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _otpStep ? _submitOtp : _submitPassword,
            child: Text(_otpStep ? 'VERIFY OTP & LOGIN' : 'LOGIN AS EMPLOYEE'),
          ),
          if (_otpStep) ...[
            const SizedBox(height: 8),
            TextButton(
              onPressed: () {
                appState.cancelOtp();
                setState(() {
                  _otpStep = false;
                  _otp.clear();
                  _error = null;
                });
              },
              child: const Text('Back to password'),
            ),
          ],
          const SizedBox(height: 14),
          const Text(
            'Development demo OTP: 123456\n'
            'Email OTP generation and delivery are disabled for this development step.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 11, color: Colors.black54),
          ),
        ],
      ),
    );
  }
}
