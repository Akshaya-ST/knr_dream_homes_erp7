
import 'package:flutter/material.dart';

import '../widgets/common.dart';

class SiteEngineerProjectsAssignedScreen extends StatelessWidget {
  const SiteEngineerProjectsAssignedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: Colors.white,
      appBar: KnrHeader(
        title: 'Site Engineer • Projects Assigned',
        showBack: true,
      ),
      body: DashboardBody(title: 'PROJECTS ASSIGNED'),
    );
  }
}