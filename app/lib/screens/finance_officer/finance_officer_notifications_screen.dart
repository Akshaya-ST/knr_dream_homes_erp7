import 'package:flutter/material.dart';

import '../../models/models.dart';
import '../widgets/common.dart';

class FinanceOfficerNotificationsScreen extends StatelessWidget {
  const FinanceOfficerNotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const RoleNotificationsScaffold(
      roleTitle: 'Finance Officer',
      role: UserRole.financeOfficer,
    );
  }
}
