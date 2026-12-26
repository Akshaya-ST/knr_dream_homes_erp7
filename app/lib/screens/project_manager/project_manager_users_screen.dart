import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../data/app_state.dart';
import '../../models/models.dart';
import '../widgets/common.dart';

class ProjectManagerUsersScreen extends StatefulWidget {
  const ProjectManagerUsersScreen({super.key});

  @override
  State<ProjectManagerUsersScreen> createState() =>
      _ProjectManagerUsersScreenState();
}

class _ProjectManagerUsersScreenState
    extends State<ProjectManagerUsersScreen> {
  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final roles = appState.currentCreatableRoles;

        return Scaffold(
          backgroundColor: KnrColors.background,
          appBar: const KnrHeader(
            title: 'Project Manager • Users & Access Control',
            showBack: true,
          ),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              FilledButton.icon(
                onPressed: roles.isEmpty
                    ? null
                    : () => _showCreateNewUserDialog(context),
                icon: const Icon(Icons.person_add_alt_1),
                label: const Text('+ CREATE NEW USER'),
              ),
              const SizedBox(height: 16),
              ...appState.users.map((u) {
                return Card(
                  child: ListTile(
                    leading: CircleAvatar(
                      child: Text(u.fullName.isNotEmpty ? u.fullName[0] : '?'),
                    ),
                    title: Text(
                      '${u.fullName} (@${u.username})',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      'Designation: ${u.role.label}\n'
                      'Email: ${u.email} • Code: ${u.employeeCode} • Active: ${u.active}',
                    ),
                    isThreeLine: true,
                  ),
                );
              }),
            ],
          ),
        );
      },
    );
  }

  void _showCreateNewUserDialog(BuildContext context) {
    final roles = appState.currentCreatableRoles;
    final nameCtrl = TextEditingController();
    final userCtrl = TextEditingController();
    final passCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    UserRole selectedRole = roles.first;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialog) => AlertDialog(
          title: const Text('Create New User'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'NAME'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: userCtrl,
                  decoration: const InputDecoration(labelText: 'USER_NAME'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: passCtrl,
                  obscureText: true,
                  decoration: const InputDecoration(labelText: 'PASSWORD'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  decoration:
                      const InputDecoration(labelText: 'EMAIL ADDRESS'),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<UserRole>(
                  value: selectedRole,
                  decoration: const InputDecoration(labelText: 'DESIGNATION'),
                  items: roles
                      .map((r) => DropdownMenuItem(
                            value: r,
                            child: Text(r.label),
                          ))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setDialog(() => selectedRole = v);
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                final created = appState.createUserSimple(
                  fullName: nameCtrl.text.trim(),
                  username: userCtrl.text.trim(),
                  password: passCtrl.text,
                  email: emailCtrl.text.trim(),
                  designation: selectedRole,
                );
                if (created != null) {
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                          'User created. Welcome email sent to ${created.email}. OTP will be emailed on first login.'),
                    ),
                  );
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                          'Could not create user: duplicate username/email or unauthorized role.'),
                    ),
                  );
                }
              },
              child: const Text('Create'),
            ),
          ],
        ),
      ),
    );
  }
}