import 'package:flutter/material.dart';

import '../widgets/common.dart';

class MdProjectUpdatesScreen extends StatelessWidget {
  const MdProjectUpdatesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: Colors.white,
      appBar: KnrHeader(title: 'MD • Project Updates', showBack: true),
      body: DashboardBody(title: 'PROJECT UPDATES'),
    );
  }
}

