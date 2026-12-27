import 'package:flutter/material.dart';

import '../widgets/common.dart';

class StockPurchaseTasksAssignedScreen extends StatelessWidget {
  const StockPurchaseTasksAssignedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: Colors.white,
      appBar: KnrHeader(
        title: 'Stock / Purchase • Tasks Assigned',
        showBack: true,
      ),
      body: DashboardBody(title: 'TASKS ASSIGNED'),
    );
  }
}
