import 'package:flutter/material.dart';

import '../widgets/common.dart';

class SiteEngineerProjectUpdatesScreen extends StatelessWidget {
  const SiteEngineerProjectUpdatesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      appBar: KnrHeader(
        title: 'Site Engineer • Project Updates',
        showBack: true,
      ),
      body: DashboardBody(title: 'PROJECT UPDATES'),
    );
  }
}
