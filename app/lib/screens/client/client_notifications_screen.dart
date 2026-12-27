import 'package:flutter/material.dart';

import '../../models/models.dart';
import '../widgets/common.dart';

class ClientNotificationsScreen extends StatelessWidget {
  const ClientNotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const RoleNotificationsScaffold(
      roleTitle: 'Client',
      role: UserRole.client,
    );
  }
}
