import 'package:flutter/material.dart';

import '../widgets/common.dart';

class TraineeTasksAssignedScreen extends StatelessWidget {
  const TraineeTasksAssignedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: Colors.white,
      appBar: KnrHeader(title: 'Trainee • Tasks Assigned', showBack: true),
      body: DashboardBody(title: 'TASKS ASSIGNED'),
    );
  }
}