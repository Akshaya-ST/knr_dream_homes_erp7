import 'package:flutter/material.dart';

import '../../models/models.dart';
import '../widgets/common.dart';

class MdNotificationsScreen extends StatelessWidget {
  const MdNotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const RoleNotificationsScaffold(
      roleTitle: 'MD / Owner',
      role: UserRole.managingDirector,
    );
  }
}
