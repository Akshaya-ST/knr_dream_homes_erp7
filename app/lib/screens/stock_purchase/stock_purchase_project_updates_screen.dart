import 'package:flutter/material.dart';

import '../widgets/common.dart';

class StockPurchaseProjectUpdatesScreen extends StatelessWidget {
  const StockPurchaseProjectUpdatesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: Colors.white,
      appBar: KnrHeader(
        title: 'Stock / Purchase • Project Updates',
        showBack: true,
      ),
      body: DashboardBody(title: 'PROJECT UPDATES'),
    );
  }
}
