import 'package:flutter/material.dart';

import '../auth/login_gateway_screen.dart';
import '../widgets/common.dart';

class IntroductionScreen extends StatelessWidget {
  const IntroductionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: KnrHeader(
        title: 'KNR DREAM HOMES',
        showBack: false,
        showLoginButton: true,
        onLoginTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => const LoginGatewayScreen(),
          ),
        ),
      ),
      body: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(20),
        children: [
          SizedBox(height: 120),
          Text(
            'Complete Home Solutions Under One Roof',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              fontSize: 22,
              fontWeight: FontWeight.w800,
            ),
          ),
          SizedBox(height: 80),
        ],
      ),
    );
  }
}
