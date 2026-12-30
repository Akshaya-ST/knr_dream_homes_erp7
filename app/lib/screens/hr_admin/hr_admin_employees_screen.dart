import 'package:flutter/material.dart';
import '../../core/theme_toggle_button.dart';
import '../../data/app_state.dart';
import '../../models/models.dart';

class HrAdminEmployeesScreen extends StatefulWidget {
  const HrAdminEmployeesScreen({super.key});
  @override
  State<HrAdminEmployeesScreen> createState() => _HrAdminEmployeesScreenState();
}

class _HrAdminEmployeesScreenState extends State<HrAdminEmployeesScreen> {
  final search = TextEditingController();
  String filter = 'All';
  bool loading = false;
  String? error;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    setState(() {
      loading = true;
      error = null;
    });
    await appState.refreshUsersRemote();
    if (!mounted) return;
    setState(() {
      loading = false;
      error = appState.usersError;
    });
  }

  List<AppUser> _visible() {
    final q = search.text.trim().toLowerCase();
    return appState.users.where((u) {
      if (u.role == UserRole.client) return false;
      final status = filter == 'All' ||
          (filter == 'Active' && u.active) ||
          (filter == 'Inactive' && !u.active);
      final query = q.isEmpty ||
          u.fullName.toLowerCase().contains(q) ||
          u.employeeCode.toLowerCase().contains(q) ||
          u.email.toLowerCase().contains(q) ||
          u.department.toLowerCase().contains(q);
      return status && query;
    }).toList();
  }

  Future<void> _edit(AppUser u) async {
    final name = TextEditingController(text: u.fullName);
    final mobile = TextEditingController(text: u.mobile);
    final dept = TextEditingController(text: u.department);
    final designation = TextEditingController(text: u.designation);
    String? errorText;
    var saving = false;
    await showDialog<void>(
        context: context,
        builder: (ctx) => StatefulBuilder(
            builder: (ctx, setDialog) => AlertDialog(
                  title: Text('Edit ${u.fullName}'),
                  content: SizedBox(
                      width: 420,
                      child: SingleChildScrollView(
                          child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _field(name, 'Full name'),
                          _field(mobile, 'Mobile'),
                          _field(dept, 'Department'),
                          _field(designation, 'Designation'),
                          if (errorText != null)
                            Text(errorText!,
                                style: const TextStyle(color: Colors.red)),
                        ],
                      ))),
                  actions: [
                    TextButton(
                        onPressed: saving ? null : () => Navigator.pop(ctx),
                        child: const Text('Cancel')),
                    FilledButton(
                        onPressed: saving
                            ? null
                            : () async {
                                if (name.text.trim().isEmpty) {
                                  setDialog(
                                      () => errorText = 'Name is required.');
                                  return;
                                }
                                setDialog(() {
                                  saving = true;
                                  errorText = null;
                                });
                                final result = await appState.updateUserRemote(
                                    userId: u.id,
                                    fullName: name.text.trim(),
                                    mobile: mobile.text.trim(),
                                    department: dept.text.trim(),
                                    designation: designation.text.trim());
                                if (!ctx.mounted) return;
                                if (result != null) {
                                  setDialog(() {
                                    saving = false;
                                    errorText = result;
                                  });
                                } else {
                                  Navigator.pop(ctx);
                                  ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                          content: Text('Employee updated.')));
                                }
                              },
                        child: saving
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2))
                            : const Text('Save')),
                  ],
                )));
    name.dispose();
    mobile.dispose();
    dept.dispose();
    designation.dispose();
  }

  Widget _field(TextEditingController c, String label) => Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: TextField(
          controller: c,
          decoration: InputDecoration(
              labelText: label, border: const OutlineInputBorder())));

  Future<void> _toggle(AppUser u) async {
    final next = !u.active;
    final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
              title: Text(next ? 'Activate employee?' : 'Deactivate employee?'),
              content: Text('Change status for ${u.fullName}?'),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(ctx, false),
                    child: const Text('Cancel')),
                FilledButton(
                    onPressed: () => Navigator.pop(ctx, true),
                    child: Text(next ? 'Activate' : 'Deactivate')),
              ],
            ));
    if (ok != true) return;
    final result = await appState.setUserActiveRemote(u.id, next);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result ?? 'Employee status updated.')));
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final users = _visible();
        final active = appState.users
            .where((u) => u.role != UserRole.client && u.active)
            .length;
        final inactive = appState.users
            .where((u) => u.role != UserRole.client && !u.active)
            .length;
        return Scaffold(
          appBar:
              AppBar(title: const Text('HR • Employee Directory'), actions: [
            IconButton(
                onPressed: loading ? null : _refresh,
                icon: const Icon(Icons.refresh)),
            const KnrThemeToggleButton(),
          ]),
          body: RefreshIndicator(
              onRefresh: _refresh,
              child: ListView(padding: const EdgeInsets.all(16), children: [
                Row(children: [
                  Expanded(child: _count('Active', active)),
                  const SizedBox(width: 10),
                  Expanded(child: _count('Inactive', inactive)),
                ]),
                const SizedBox(height: 14),
                TextField(
                    controller: search,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                        hintText: 'Search name, code, email or department',
                        prefixIcon: const Icon(Icons.search),
                        suffixIcon: search.text.isEmpty
                            ? null
                            : IconButton(
                                onPressed: () {
                                  search.clear();
                                  setState(() {});
                                },
                                icon: const Icon(Icons.clear)),
                        border: const OutlineInputBorder())),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                    value: filter,
                    decoration: const InputDecoration(
                        labelText: 'Status', border: OutlineInputBorder()),
                    items: const ['All', 'Active', 'Inactive']
                        .map((v) => DropdownMenuItem(value: v, child: Text(v)))
                        .toList(),
                    onChanged: (v) => setState(() => filter = v ?? 'All')),
                const SizedBox(height: 12),
                if (loading && appState.users.isEmpty)
                  const Center(
                      child: Padding(
                          padding: EdgeInsets.all(30),
                          child: CircularProgressIndicator()))
                else if (error != null && appState.users.isEmpty)
                  ListTile(
                      title: Text(error!),
                      trailing: TextButton(
                          onPressed: _refresh, child: const Text('Retry')))
                else if (users.isEmpty)
                  const Padding(
                      padding: EdgeInsets.all(30),
                      child: Center(
                          child: Text('No employees match this filter.')))
                else
                  for (final u in users)
                    Card(
                        child: ListTile(
                      leading: CircleAvatar(
                          child: Text(u.fullName.isEmpty
                              ? '?'
                              : u.fullName[0].toUpperCase())),
                      title: Text(u.fullName,
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: Text(
                          '${u.employeeCode} • ${u.role.label}\n${u.department} • ${u.designation}\n${u.email}\n${u.active ? 'Active' : 'Inactive'}'),
                      isThreeLine: true,
                      trailing: PopupMenuButton<String>(
                          onSelected: (v) {
                            if (v == 'edit') _edit(u);
                            if (v == 'status') _toggle(u);
                          },
                          itemBuilder: (_) => [
                                const PopupMenuItem(
                                    value: 'edit', child: Text('Edit details')),
                                PopupMenuItem(
                                    value: 'status',
                                    child: Text(
                                        u.active ? 'Deactivate' : 'Activate')),
                              ]),
                    )),
              ])),
        );
      });

  Widget _count(String label, int count) => Card(
      child: Padding(
          padding: const EdgeInsets.all(14),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label),
            const SizedBox(height: 6),
            Text('$count', style: Theme.of(context).textTheme.headlineSmall),
          ])));
}
