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

class _ProjectManagerUsersScreenState extends State<ProjectManagerUsersScreen> {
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
            title: 'Project Manager • Users & Access Control',
            showBack: true,
          ),
          body: appState.usersLoading && appState.users.isEmpty
              ? const Center(child: CircularProgressIndicator())
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    if (appState.usersError != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Text(
                          appState.usersError!,
                          style: const TextStyle(color: Colors.red),
                        ),
                      ),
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
                            child: Text(
                              u.fullName.isNotEmpty
                                  ? u.fullName[0].toUpperCase()
                                  : '?',
                            ),
                          ),
                          title: Text(
                            '${u.fullName} (@${u.username})',
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          subtitle: Text(
                            'Designation: ${u.role.label}\n'
                            'Email: ${u.email} • '
                            'Code: ${u.employeeCode} • '
                            'Active: ${u.active}',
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

    if (roles.isEmpty) return;

    final nameCtrl = TextEditingController();
    final userCtrl = TextEditingController();
    final passCtrl = TextEditingController();
    final emailCtrl = TextEditingController();

    UserRole selectedRole = roles.first;
    bool isCreating = false;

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
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'NAME',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: userCtrl,
                  decoration: const InputDecoration(
                    labelText: 'USER_NAME',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: passCtrl,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'PASSWORD',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'EMAIL ADDRESS',
                  ),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<UserRole>(
                  value: selectedRole,
                  decoration: const InputDecoration(
                    labelText: 'DESIGNATION',
                  ),
                  items: roles.map((r) {
                    return DropdownMenuItem<UserRole>(
                      value: r,
                      child: Text(r.label),
                    );
                  }).toList(),
                  onChanged: isCreating
                      ? null
                      : (value) {
                          if (value != null) {
                            setDialog(() {
                              selectedRole = value;
                            });
                          }
                        },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: isCreating ? null : () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: isCreating
                  ? null
                  : () async {
                      final name = nameCtrl.text.trim();
                      final username = userCtrl.text.trim();
                      final password = passCtrl.text;
                      final email = emailCtrl.text.trim();

                      if (name.isEmpty ||
                          username.isEmpty ||
                          password.isEmpty ||
                          email.isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Please fill in all fields.',
                            ),
                          ),
                        );
                        return;
                      }

                      setDialog(() {
                        isCreating = true;
                      });

                      final error = await appState.createUserRemote(
                        fullName: name,
                        username: username,
                        password: password,
                        email: email,
                        designation: selectedRole,
                      );

                      if (!mounted) return;

                      if (error == null) {
                        Navigator.pop(ctx);

                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'User $username created successfully.',
                            ),
                          ),
                        );
                      } else {
                        setDialog(() {
                          isCreating = false;
                        });

                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(error),
                          ),
                        );
                      }
                    },
              child: isCreating
                  ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                      ),
                    )
                  : const Text('Create'),
            ),
          ],
        ),
      ),
    ).then((_) {
      nameCtrl.dispose();
      userCtrl.dispose();
      passCtrl.dispose();
      emailCtrl.dispose();
    });
  }
}
