import 'package:flutter/material.dart';

import '../widgets/common.dart';

class SiteEngineerTasksAssignedScreen extends StatelessWidget {
  const SiteEngineerTasksAssignedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: Colors.white,
      appBar: KnrHeader(
        title: 'Site Engineer • Tasks Assigned',
        showBack: true,
      ),
      body: DashboardBody(title: 'TASKS ASSIGNED'),
    );
  }
}
