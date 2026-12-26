import 'package:flutter/material.dart';

import '../widgets/common.dart';

class TraineeProjectsAssignedScreen extends StatelessWidget {
  const TraineeProjectsAssignedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: Colors.white,
      appBar: KnrHeader(title: 'Trainee • Projects Assigned', showBack: true),
      body: DashboardBody(title: 'PROJECTS ASSIGNED'),
    );
  }
}