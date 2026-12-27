import 'package:flutter/material.dart';

import '../widgets/common.dart';

class SystemAdminProfileScreen extends StatelessWidget {
  const SystemAdminProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const RoleProfileScaffold(roleTitle: 'System Admin Profile');
  }
}
