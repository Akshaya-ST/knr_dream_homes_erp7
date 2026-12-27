import 'package:flutter/material.dart';

import '../widgets/common.dart';

class HrAdminTasksAssignedScreen extends StatelessWidget {
  const HrAdminTasksAssignedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: Colors.white,
      appBar: KnrHeader(title: 'HR Admin • Tasks Assigned', showBack: true),
      body: DashboardBody(title: 'TASKS ASSIGNED'),
    );
  }
}
