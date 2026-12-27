import 'package:flutter/material.dart';

import '../widgets/employee_work_screen.dart';

class SiteEngineerTasksAssignedScreen extends StatelessWidget {
  const SiteEngineerTasksAssignedScreen({super.key});

  @override
  Widget build(BuildContext context) => const EmployeeWorkScreen(
        title: 'Site Engineer • My Projects & Tasks',
      );
}
