
import 'package:flutter/material.dart';

import '../widgets/common.dart';

class HrAdminProjectUpdatesScreen extends StatelessWidget {
  const HrAdminProjectUpdatesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: Colors.white,
      appBar: KnrHeader(title: 'HR Admin • Project Updates', showBack: true),
      body: DashboardBody(title: 'PROJECT UPDATES'),
    );
  }
}