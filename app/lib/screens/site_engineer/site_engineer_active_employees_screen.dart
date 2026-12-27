import 'package:flutter/material.dart';

import '../widgets/common.dart';

class SiteEngineerActiveEmployeesScreen extends StatelessWidget {
  const SiteEngineerActiveEmployeesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: Colors.white,
      appBar: KnrHeader(
        title: 'Site Engineer • Active Employees',
        showBack: true,
      ),
      body: DashboardBody(title: 'ACTIVE EMPLOYEES'),
    );
  }
}
