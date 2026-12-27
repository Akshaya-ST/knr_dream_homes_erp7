import 'package:flutter/material.dart';

import '../widgets/common.dart';

class FinanceOfficerProjectsAssignedScreen extends StatelessWidget {
  const FinanceOfficerProjectsAssignedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: Colors.white,
      appBar: KnrHeader(
        title: 'Finance Officer • Projects Assigned',
        showBack: true,
      ),
      body: DashboardBody(title: 'PROJECTS ASSIGNED'),
    );
  }
}
