import 'package:flutter/material.dart';

import 'common.dart';

class UsersAccessDashboard extends StatelessWidget {
  const UsersAccessDashboard({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: Colors.white,
      appBar: KnrHeader(title: 'Users & Access Control', showBack: true),
      body: DashboardBody(title: 'USERS & ACCESS CONTROL'),
    );
  }
}
