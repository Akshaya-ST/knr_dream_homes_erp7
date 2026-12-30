import 'package:flutter/material.dart';

import '../widgets/common.dart';

class TraineeActiveEmployeesScreen extends StatelessWidget {
  const TraineeActiveEmployeesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      appBar: KnrHeader(title: 'Trainee • Active Employees', showBack: true),
      body: DashboardBody(title: 'ACTIVE EMPLOYEES'),
    );
  }
}
