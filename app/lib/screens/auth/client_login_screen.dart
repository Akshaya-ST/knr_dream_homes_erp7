import 'package:flutter/material.dart';

import '../../data/app_state.dart';
import '../widgets/common.dart';

class ClientLoginScreen extends StatefulWidget {
  const ClientLoginScreen({super.key});

  @override
  State<ClientLoginScreen> createState() => _ClientLoginScreenState();
}

class _ClientLoginScreenState extends State<ClientLoginScreen> {
  final _id = TextEditingController(text: 'client');
  final _pw = TextEditingController(text: 'Client@123');
  final _otp = TextEditingController();
  String? _error;
  bool _otpStep = false;

  @override
  void dispose() {
    _id.dispose();
    _pw.dispose();
    _otp.dispose();
    super.dispose();
  }

  Future<void> _submitPassword() async {
    setState(() => _error = null);
    final err = appState.login(_id.text, _pw.text, clientPortal: true);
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
        title: _otpStep ? 'OTP Verification' : 'Client Login',
      ),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Icon(
            _otpStep
                ? Icons.mark_email_read_outlined
                : Icons.home_work_outlined,
            size: 56,
            color: const Color(0xFF0F4E91),
          ),
          const SizedBox(height: 12),
          Text(
            _otpStep ? 'Enter development OTP' : 'KNR Client Portal',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          if (_otpStep) ...[
            Text(
              'Enter the 6-digit development OTP shown in the project setup instructions.',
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
                prefixIcon: Icon(Icons.person_outline),
                labelText: 'Client ID / Mobile / Email',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _pw,
              obscureText: true,
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.lock_outline),
                labelText: 'Password',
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
                helperText: 'Required once every 12 hours',
              ),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () async {
                  final err = await appState.resendOtpRemote();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(err ?? 'OTP request completed.'),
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
            child: Text(_otpStep ? 'VERIFY OTP & LOGIN' : 'LOGIN AS CLIENT'),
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
            'Demo client: client / Client@123\nDemo OTP: 123456',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 11, color: Colors.black54),
          ),
        ],
      ),
    );
  }
}
