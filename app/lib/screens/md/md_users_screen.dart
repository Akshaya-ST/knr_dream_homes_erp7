import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../data/app_state.dart';
import '../../models/models.dart';
import '../widgets/common.dart';

class MdUsersScreen extends StatefulWidget {
  const MdUsersScreen({super.key});

  @override
  State<MdUsersScreen> createState() => _MdUsersScreenState();
}

class _MdUsersScreenState extends State<MdUsersScreen> {
  @override
  void initState() {
    super.initState();
    appState.refreshUsersRemote();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final roles = appState.currentCreatableRoles;

        return Scaffold(
          backgroundColor: KnrColors.background,
          appBar: const KnrHeader(
            title: 'MD • Users & Access Control',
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
                    trailing: PopupMenuButton<String>(
                      onSelected: (action) {
                        if (action == 'edit') _showEditUserDialog(context, u);
                        if (action == 'toggle') {
                          _changeUserStatus(context, u.id, !u.active);
                        }
                      },
                      itemBuilder: (_) => [
                        const PopupMenuItem(value: 'edit', child: Text('Edit details')),
                        PopupMenuItem(
                          value: 'toggle',
                          child: Text(u.active ? 'Deactivate' : 'Activate'),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ],
          ),
        );
      },
    );
  }


  Future<void> _changeUserStatus(BuildContext context, String id, bool active) async {
    final error = await appState.setUserActiveRemote(id, active);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(error ?? (active ? 'User activated.' : 'User deactivated.'))),
    );
  }

  void _showEditUserDialog(BuildContext context, AppUser user) {
    final name = TextEditingController(text: user.fullName);
    final mobile = TextEditingController(text: user.mobile);
    final department = TextEditingController(text: user.department);
    final designation = TextEditingController(text: user.designation);
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Edit User Details'),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: name, decoration: const InputDecoration(labelText: 'Full name')),
            TextField(controller: mobile, decoration: const InputDecoration(labelText: 'Mobile')),
            TextField(controller: department, decoration: const InputDecoration(labelText: 'Department')),
            TextField(controller: designation, decoration: const InputDecoration(labelText: 'Designation')),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancel')),
          FilledButton(
            onPressed: () async {
              final error = await appState.updateUserRemote(
                userId: user.id,
                fullName: name.text.trim(),
                mobile: mobile.text.trim(),
                department: department.text.trim(),
                designation: designation.text.trim(),
              );
              if (!dialogContext.mounted) return;
              Navigator.pop(dialogContext);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(error ?? 'User details updated.')),
              );
            },
            child: const Text('Save changes'),
          ),
        ],
      ),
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
              onPressed: () async {
                final error = await appState.createUserRemote(
                  fullName: nameCtrl.text.trim(),
                  username: userCtrl.text.trim(),
                  password: passCtrl.text,
                  email: emailCtrl.text.trim(),
                  designation: selectedRole,
                );
                if (!ctx.mounted) return;
                if (error == null) {
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('User created and saved to PostgreSQL.')),
                  );
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Could not create user: $error')),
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