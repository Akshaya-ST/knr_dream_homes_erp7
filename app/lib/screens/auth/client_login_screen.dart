import 'package:flutter/material.dart';

import '../../data/app_state.dart';
import '../widgets/common.dart';

class ClientLoginScreen extends StatefulWidget {
  const ClientLoginScreen({super.key});

  @override
  State<ClientLoginScreen> createState() => _ClientLoginScreenState();
}

class _ClientLoginScreenState extends State<ClientLoginScreen> {
  final _id = TextEditingController();
  final _pw = TextEditingController();
  final _otp = TextEditingController();

  String? _error;
  bool _otpStep = false;
  bool _obscure = true;
  bool _loading = false;

  @override
  void dispose() {
    _id.dispose();
    _pw.dispose();
    _otp.dispose();
    super.dispose();
  }

  Future<void> _submitPassword() async {
    if (_loading) return;

    setState(() {
      _error = null;
      _loading = true;
    });

    final err = await appState.loginRemote(
      _id.text.trim(),
      _pw.text,
      clientPortal: true,
    );

    if (!mounted) return;

    setState(() {
      _loading = false;
    });

    if (err != null) {
      setState(() {
        _error = err;
      });
      return;
    }

    if (appState.awaitingOtp) {
      setState(() {
        _otpStep = true;
      });
      return;
    }

    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  Future<void> _submitOtp() async {
    if (_loading) return;

    setState(() {
      _error = null;
      _loading = true;
    });

    final err = await appState.verifyOtpRemote(_otp.text.trim());

    if (!mounted) return;

    setState(() {
      _loading = false;
    });

    if (err != null) {
      setState(() {
        _error = err;
      });
      return;
    }

    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  Future<void> _resendOtp() async {
    if (_loading) return;

    setState(() {
      _error = null;
      _loading = true;
    });

    final err = await appState.resendOtpRemote();

    if (!mounted) return;

    setState(() {
      _loading = false;
      _error = err;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          err ?? 'OTP request completed.',
        ),
      ),
    );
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
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          if (_otpStep) ...[
            const Text(
              'Enter the OTP provided by the authentication system.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                color: Colors.black54,
              ),
            ),
            const SizedBox(height: 6),
          ],
          const SizedBox(height: 14),
          if (!_otpStep) ...[
            TextField(
              controller: _id,
              enabled: !_loading,
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.person_outline),
                labelText: 'Client ID / Username / Mobile / Email',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _pw,
              enabled: !_loading,
              obscureText: _obscure,
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.lock_outline),
                labelText: 'Password',
                suffixIcon: IconButton(
                  icon: Icon(
                    _obscure
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                  ),
                  onPressed: () {
                    setState(() {
                      _obscure = !_obscure;
                    });
                  },
                ),
              ),
            ),
          ] else ...[
            TextField(
              controller: _otp,
              enabled: !_loading,
              keyboardType: TextInputType.number,
              maxLength: 6,
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.pin_outlined),
                labelText: '6-digit OTP',
              ),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: _loading ? null : _resendOtp,
                child: const Text('Resend OTP'),
              ),
            ),
          ],
          if (_error != null) ...[
            const SizedBox(height: 6),
            Text(
              _error!,
              style: const TextStyle(color: Colors.red),
            ),
          ],
          const SizedBox(height: 16),
          FilledButton(
            onPressed:
                _loading ? null : (_otpStep ? _submitOtp : _submitPassword),
            child: _loading
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : Text(
                    _otpStep ? 'VERIFY OTP & LOGIN' : 'LOGIN AS CLIENT',
                  ),
          ),
          if (_otpStep) ...[
            const SizedBox(height: 8),
            TextButton(
              onPressed: _loading
                  ? null
                  : () {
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
        ],
      ),
    );
  }
}
