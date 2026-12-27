import 'package:flutter/material.dart';

import '../../models/models.dart';
import '../widgets/common.dart';

class HrAdminNotificationsScreen extends StatelessWidget {
  const HrAdminNotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const RoleNotificationsScaffold(
      roleTitle: 'HR Admin',
      role: UserRole.hrAdmin,
    );
  }
}
