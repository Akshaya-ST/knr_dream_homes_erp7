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
                        if (action == 'role') _showRoleDialog(context, u);
                        if (action == 'permissions') {
                          _showPermissionsDialog(context, u);
                        }
                        if (action == 'toggle') {
                          _changeUserStatus(context, u.id, !u.active);
                        }
                      },
                      itemBuilder: (_) => [
                        const PopupMenuItem(
                            value: 'edit', child: Text('Edit details')),
                        if (appState.currentUser?.id != u.id &&
                            appState.currentUser != null &&
                            u.role.hierarchyLevel <
                                appState.currentUser!.role.hierarchyLevel)
                          const PopupMenuItem(
                              value: 'role', child: Text('Change role')),
                        const PopupMenuItem(
                            value: 'permissions',
                            child: Text('View permissions')),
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

  Future<void> _changeUserStatus(
      BuildContext context, String id, bool active) async {
    final error = await appState.setUserActiveRemote(id, active);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
          content: Text(
              error ?? (active ? 'User activated.' : 'User deactivated.'))),
    );
  }

  Future<void> _showRoleDialog(BuildContext context, AppUser user) async {
    final actor = appState.currentUser;
    if (actor == null ||
        actor.id == user.id ||
        user.role.hierarchyLevel >= actor.role.hierarchyLevel) {
      return;
    }
    final options = UserRole.values
        .where((role) =>
            role != UserRole.superAdmin &&
            role.hierarchyLevel < actor.role.hierarchyLevel)
        .toList();
    var selected = user.role;
    if (!options.contains(selected)) selected = options.first;
    final confirmed = await showDialog<UserRole>(
      context: context,
      builder: (ctx) => StatefulBuilder(
          builder: (ctx, setDialog) => AlertDialog(
                title: Text('Change role • ${user.fullName}'),
                content: DropdownButtonFormField<UserRole>(
                  value: selected,
                  decoration: const InputDecoration(labelText: 'New role'),
                  items: options
                      .map((role) => DropdownMenuItem(
                          value: role, child: Text(role.label)))
                      .toList(),
                  onChanged: (value) {
                    if (value != null) setDialog(() => selected = value);
                  },
                ),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('Cancel')),
                  FilledButton(
                      onPressed: () => Navigator.pop(ctx, selected),
                      child: const Text('Update role')),
                ],
              )),
    );
    if (confirmed == null || !context.mounted) return;
    final error =
        await appState.updateUserRoleRemote(userId: user.id, role: confirmed);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
          content: Text(error ??
              'Role updated. The employee must sign in again for the new role to take effect.')),
    );
  }

  Future<void> _showPermissionsDialog(
      BuildContext context, AppUser user) async {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Effective permissions • ${user.fullName}'),
        content: const SizedBox(
          width: 480,
          child: Center(child: CircularProgressIndicator()),
        ),
      ),
    );
    final result = await appState.getUserPermissionsRemote(user.id);
    if (!context.mounted) return;
    Navigator.of(context, rootNavigator: true).pop();
    if (result == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Unable to load permissions from the backend.')),
      );
      return;
    }
    final permissions = result['permissions'];
    if (permissions is! Map) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Permissions • ${user.fullName}'),
        content: SizedBox(
          width: 520,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Role: ${result['role'] ?? user.role.name}',
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 12),
                for (final entry in permissions.entries)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(entry.key.toString().toUpperCase(),
                            style:
                                const TextStyle(fontWeight: FontWeight.w700)),
                        Text(entry.value is Iterable
                            ? (entry.value as Iterable).join(', ')
                            : entry.value.toString()),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
        ],
      ),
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
            TextField(
                controller: name,
                decoration: const InputDecoration(labelText: 'Full name')),
            TextField(
                controller: mobile,
                decoration: const InputDecoration(labelText: 'Mobile')),
            TextField(
                controller: department,
                decoration: const InputDecoration(labelText: 'Department')),
            TextField(
                controller: designation,
                decoration: const InputDecoration(labelText: 'Designation')),
          ]),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel')),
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
                  decoration: const InputDecoration(labelText: 'EMAIL ADDRESS'),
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
                    const SnackBar(
                        content: Text('User created and saved to PostgreSQL.')),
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
