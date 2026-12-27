import 'package:flutter/material.dart';

import '../widgets/common.dart';

class FinanceOfficerTasksAssignedScreen extends StatelessWidget {
  const FinanceOfficerTasksAssignedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: Colors.white,
      appBar: KnrHeader(
        title: 'Finance Officer • Tasks Assigned',
        showBack: true,
      ),
      body: DashboardBody(title: 'TASKS ASSIGNED'),
    );
  }
}
