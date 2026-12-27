import 'package:flutter/material.dart';

import '../../models/models.dart';
import '../widgets/common.dart';

class SiteEngineerNotificationsScreen extends StatelessWidget {
  const SiteEngineerNotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const RoleNotificationsScaffold(
      roleTitle: 'Site Engineer',
      role: UserRole.siteEngineer,
    );
  }
}
