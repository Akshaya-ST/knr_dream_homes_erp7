import 'package:flutter/material.dart';

import '../widgets/common.dart';

class ClientActiveEmployeesScreen extends StatelessWidget {
  const ClientActiveEmployeesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: Colors.white,
      appBar: KnrHeader(title: 'Client • Active Employees', showBack: true),
      body: DashboardBody(title: 'ACTIVE EMPLOYEES'),
    );
  }
}
