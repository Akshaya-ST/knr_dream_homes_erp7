import 'package:flutter/material.dart';

import '../widgets/common.dart';

class FinanceOfficerProjectUpdatesScreen extends StatelessWidget {
  const FinanceOfficerProjectUpdatesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: Colors.white,
      appBar: KnrHeader(
        title: 'Finance Officer • Project Updates',
        showBack: true,
      ),
      body: DashboardBody(title: 'PROJECT UPDATES'),
    );
  }
}
