import 'package:flutter/material.dart';

import '../widgets/common.dart';

class SystemAdminActiveEmployeesScreen extends StatelessWidget {
  const SystemAdminActiveEmployeesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: Colors.white,
      appBar: KnrHeader(
        title: 'System Admin • Active Employees',
        showBack: true,
      ),
      body: DashboardBody(title: 'ACTIVE EMPLOYEES'),
    );
  }
}
