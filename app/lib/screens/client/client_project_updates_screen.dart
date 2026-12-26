import 'package:flutter/material.dart';

import '../widgets/common.dart';

class ClientProjectUpdatesScreen extends StatelessWidget {
  const ClientProjectUpdatesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: Colors.white,
      appBar: KnrHeader(title: 'Client • Project Updates', showBack: true),
      body: DashboardBody(title: 'PROJECT UPDATES'),
    );
  }
}
