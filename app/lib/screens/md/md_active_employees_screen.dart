import 'package:flutter/material.dart';

import '../widgets/common.dart';

class MdActiveEmployeesScreen extends StatelessWidget {
  const MdActiveEmployeesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: Colors.white,
      appBar: KnrHeader(title: 'MD • Active Employees', showBack: true),
      body: DashboardBody(title: 'ACTIVE EMPLOYEES'),
    );
  }
}
