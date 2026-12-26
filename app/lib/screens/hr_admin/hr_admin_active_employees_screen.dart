import 'package:flutter/material.dart';

import '../widgets/common.dart';

class HrAdminActiveEmployeesScreen extends StatelessWidget {
  const HrAdminActiveEmployeesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: Colors.white,
      appBar: KnrHeader(title: 'HR Admin • Active Employees', showBack: true),
      body: DashboardBody(title: 'ACTIVE EMPLOYEES'),
    );
  }
}
