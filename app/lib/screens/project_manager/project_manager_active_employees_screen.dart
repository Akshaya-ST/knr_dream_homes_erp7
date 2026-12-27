import 'package:flutter/material.dart';

import '../widgets/common.dart';

class ProjectManagerActiveEmployeesScreen extends StatelessWidget {
  const ProjectManagerActiveEmployeesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: Colors.white,
      appBar: KnrHeader(
        title: 'Project Manager • Active Employees',
        showBack: true,
      ),
      body: DashboardBody(title: 'ACTIVE EMPLOYEES'),
    );
  }
}
