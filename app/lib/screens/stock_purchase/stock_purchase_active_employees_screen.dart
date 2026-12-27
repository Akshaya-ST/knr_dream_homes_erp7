import 'package:flutter/material.dart';

import '../widgets/common.dart';

class StockPurchaseActiveEmployeesScreen extends StatelessWidget {
  const StockPurchaseActiveEmployeesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: Colors.white,
      appBar: KnrHeader(
        title: 'Stock / Purchase • Active Employees',
        showBack: true,
      ),
      body: DashboardBody(title: 'ACTIVE EMPLOYEES'),
    );
  }
}
