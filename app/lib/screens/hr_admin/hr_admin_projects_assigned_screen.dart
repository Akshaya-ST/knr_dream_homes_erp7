import 'package:flutter/material.dart';

import '../widgets/common.dart';

class HrAdminProjectsAssignedScreen extends StatelessWidget {
  const HrAdminProjectsAssignedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: Colors.white,
      appBar: KnrHeader(
        title: 'HR Admin • Projects Assigned',
        showBack: true,
      ),
      body: DashboardBody(title: 'PROJECTS ASSIGNED'),
    );
  }
}
