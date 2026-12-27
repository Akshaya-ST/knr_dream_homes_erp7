import 'package:flutter/material.dart';

import '../../models/models.dart';
import '../widgets/common.dart';

class TraineeNotificationsScreen extends StatelessWidget {
  const TraineeNotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const RoleNotificationsScaffold(
      roleTitle: 'Trainee',
      role: UserRole.trainee,
    );
  }
}
