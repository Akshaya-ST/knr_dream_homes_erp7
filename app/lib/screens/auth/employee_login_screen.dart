
import 'package:flutter/material.dart';

import '../../data/app_state.dart';
import '../widgets/common.dart';

class EmployeeLoginScreen extends StatefulWidget {
  const EmployeeLoginScreen({super.key});

  @override
  State<EmployeeLoginScreen> createState() =>
      _EmployeeLoginScreenState();
}

class _EmployeeLoginScreenState
    extends State<EmployeeLoginScreen> {
  final _id = TextEditingController(text: 'md');
  final _pw = TextEditingController(text: 'Md@12345');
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
      clientPortal: false,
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

    Navigator.of(context).popUntil(
      (route) => route.isFirst,
    );
  }

  Future<void> _submitOtp() async {
    if (_loading) return;

    setState(() {
      _error = null;
      _loading = true;
    });

    final err = await appState.verifyOtpRemote(
      _otp.text.trim(),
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

    Navigator.of(context).popUntil(
      (route) => route.isFirst,
    );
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
          err ??
              'Demo OTP remains 123456. No email is sent in this development build.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      // Inherit the active light/dark theme.
      // Do not hardcode Colors.white here.
      appBar: KnrHeader(
        title: _otpStep
            ? 'OTP Verification'
            : 'Employee Login',
      ),

      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Icon(
            _otpStep
                ? Icons.mark_email_read_outlined
                : Icons.badge_outlined,
            size: 56,
            color: colors.primary,
          ),

          const SizedBox(height: 12),

          Text(
            _otpStep
                ? 'Enter development OTP'
                : 'KNR Employee Portal',
            textAlign: TextAlign.center,
            style: theme.textTheme.titleLarge?.copyWith(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: colors.onSurface,
            ),
          ),

          const SizedBox(height: 6),

          if (_otpStep) ...[
            Text(
              'For this development build, use the fixed demo OTP: 123456. Email OTP delivery is disabled.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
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
                prefixIcon: Icon(Icons.badge_outlined),
                labelText:
                    'Employee ID / Username / Mobile',
              ),
            ),

            const SizedBox(height: 12),

            TextField(
              controller: _pw,
              enabled: !_loading,
              obscureText: _obscure,
              decoration: InputDecoration(
                prefixIcon: const Icon(
                  Icons.lock_outline,
                ),
                labelText: 'Password',
                suffixIcon: IconButton(
                  icon: Icon(
                    _obscure
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                  ),
                  onPressed: _loading
                      ? null
                      : () {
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
                helperText: 'Development demo OTP: 123456',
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
              style: TextStyle(
                color: colors.error,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],

          const SizedBox(height: 16),

          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _loading
                  ? null
                  : (_otpStep
                      ? _submitOtp
                      : _submitPassword),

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
                      _otpStep
                          ? 'VERIFY OTP & LOGIN'
                          : 'LOGIN AS EMPLOYEE',
                    ),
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

          if (!_otpStep) ...[
            const SizedBox(height: 14),

            Text(
              'Development demo OTP: 123456\n'
              'Email OTP generation and delivery are disabled for this development step.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                fontSize: 11,
                color: colors.onSurfaceVariant,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
