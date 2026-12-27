import 'package:flutter/material.dart';

import '../widgets/common.dart';

class TraineeProjectUpdatesScreen extends StatelessWidget {
  const TraineeProjectUpdatesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: Colors.white,
      appBar: KnrHeader(title: 'Trainee • Project Updates', showBack: true),
      body: DashboardBody(title: 'PROJECT UPDATES'),
    );
  }
}
