import 'package:flutter/material.dart';

import '../widgets/common.dart';

class FinanceOfficerActiveEmployeesScreen extends StatelessWidget {
  const FinanceOfficerActiveEmployeesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: Colors.white,
      appBar: KnrHeader(
        title: 'Finance Officer • Active Employees',
        showBack: true,
      ),
      body: DashboardBody(title: 'ACTIVE EMPLOYEES'),
    );
  }
}
