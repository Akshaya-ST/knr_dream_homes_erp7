import 'package:flutter/material.dart';

import '../../models/models.dart';
import '../widgets/common.dart';

class SystemAdminNotificationsScreen extends StatelessWidget {
  const SystemAdminNotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const RoleNotificationsScaffold(
      roleTitle: 'System Admin',
      role: UserRole.superAdmin,
    );
  }
}
