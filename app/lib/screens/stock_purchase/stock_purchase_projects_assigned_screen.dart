import 'package:flutter/material.dart';

import '../widgets/common.dart';

class StockPurchaseProjectsAssignedScreen extends StatelessWidget {
  const StockPurchaseProjectsAssignedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: Colors.white,
      appBar: KnrHeader(
        title: 'Stock / Purchase • Projects Assigned',
        showBack: true,
      ),
      body: DashboardBody(title: 'PROJECTS ASSIGNED'),
    );
  }
}   