import 'package:flutter/material.dart';

import '../../models/models.dart';
import '../widgets/common.dart';

class StockPurchaseNotificationsScreen extends StatelessWidget {
  const StockPurchaseNotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const RoleNotificationsScaffold(
      roleTitle: 'Stock / Purchase',
      role: UserRole.storePurchaseOfficer,
    );
  }
} 