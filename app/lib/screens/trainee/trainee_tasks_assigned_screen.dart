import 'package:flutter/material.dart';

import '../widgets/employee_work_screen.dart';

class TraineeTasksAssignedScreen extends StatelessWidget {
  const TraineeTasksAssignedScreen({super.key});

  @override
  Widget build(BuildContext context) => const EmployeeWorkScreen(
        title: 'Trainee • My Projects & Tasks',
      );
}
