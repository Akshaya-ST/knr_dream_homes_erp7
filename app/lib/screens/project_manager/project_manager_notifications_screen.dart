import 'package:flutter/material.dart';

import '../../models/models.dart';
import '../widgets/common.dart';

class ProjectManagerNotificationsScreen extends StatelessWidget {
  const ProjectManagerNotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const RoleNotificationsScaffold(
      roleTitle: 'Project Manager',
      role: UserRole.projectManager,
    );
  }
}
