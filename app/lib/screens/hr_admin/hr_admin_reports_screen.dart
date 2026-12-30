import 'package:flutter/material.dart';

import '../../core/theme_toggle_button.dart';
import '../../data/app_state.dart';
import '../../models/models.dart';

class HrAdminReportsScreen extends StatefulWidget {
  const HrAdminReportsScreen({super.key});

  @override
  State<HrAdminReportsScreen> createState() => _HrAdminReportsScreenState();
}

class _HrAdminReportsScreenState extends State<HrAdminReportsScreen> {
  bool loading = false;
  String? error;
  final Map<String, Set<String>> projectUsers = {};
  final Set<String> assignmentFailures = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (loading) return;
    setState(() {
      loading = true;
      error = null;
      assignmentFailures.clear();
    });
    try {
      await Future.wait([
        appState.refreshUsersRemote(),
        appState.refreshProjectsRemote(),
      ]);
      if (!mounted) return;

      final nextProjectUsers = <String, Set<String>>{};
      for (final project in appState.remoteProjects) {
        final projectId = project['id']?.toString() ?? '';
        if (projectId.isEmpty) continue;
        try {
          final rows = await appState.api.listProjectAssignments(projectId);
          nextProjectUsers[projectId] = rows
              .map((row) => row['userId']?.toString() ?? '')
              .where((id) => id.isNotEmpty)
              .toSet();
        } catch (_) {
          assignmentFailures.add(projectId);
        }
        if (!mounted) return;
      }

      projectUsers
        ..clear()
        ..addAll(nextProjectUsers);
      if (appState.usersError != null || appState.projectsError != null) {
        error =
            'Employee or project data could not be fully loaded. Refresh after checking the backend connection and your access permissions.';
      } else if (assignmentFailures.isNotEmpty) {
        error =
            'Some project assignment lists could not be loaded. Allocation figures may be incomplete.';
      }
    } catch (e) {
      error = 'Unable to load workforce reports: $e';
    } finally {
      if (mounted) {
        setState(() => loading = false);
      }
    }
  }

  List<AppUser> get employees =>
      appState.users.where((u) => u.role != UserRole.client).toList();

  Map<String, int> _groupBy(Iterable<String> values) {
    final result = <String, int>{};
    for (final value in values) {
      final key = value.trim().isEmpty ? 'Not specified' : value.trim();
      result[key] = (result[key] ?? 0) + 1;
    }
    return result;
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: appState,
      builder: (context, _) {
        final staff = employees;
        final active = staff.where((u) => u.active).length;
        final inactive = staff.length - active;
        final departments = _groupBy(staff.map((u) => u.department));
        final roles = _groupBy(staff.map((u) => u.role.label));
        final assignedIds = projectUsers.values.expand((ids) => ids).toSet();
        final assignedStaff =
            staff.where((u) => assignedIds.contains(u.id)).length;
        final unassignedStaff = staff.length - assignedStaff;
        final allocationCounts = <String, int>{};
        for (final entry in projectUsers.entries) {
          for (final userId in entry.value) {
            allocationCounts[userId] = (allocationCounts[userId] ?? 0) + 1;
          }
        }
        final multiProjectStaff =
            staff.where((u) => (allocationCounts[u.id] ?? 0) > 1).length;

        return Scaffold(
          appBar: AppBar(
            title: const Text('HR • Workforce Reports'),
            actions: [
              IconButton(
                tooltip: 'Refresh reports',
                onPressed: loading ? null : _load,
                icon: const Icon(Icons.refresh),
              ),
              const KnrThemeToggleButton(),
            ],
          ),
          body: RefreshIndicator(
            onRefresh: _load,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              children: [
                if (loading) const LinearProgressIndicator(),
                if (error != null)
                  Card(
                    child: ListTile(
                      leading: const Icon(Icons.info_outline),
                      title: Text(error!),
                    ),
                  ),
                Text('Workforce overview',
                    style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 12),
                GridView.count(
                  crossAxisCount:
                      MediaQuery.of(context).size.width > 650 ? 4 : 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                  childAspectRatio: 1.7,
                  children: [
                    _metric(
                        'Total employees', staff.length, Icons.people_outline),
                    _metric('Active employees', active, Icons.person_outline),
                    _metric('Inactive employees', inactive,
                        Icons.person_off_outlined),
                    _metric('Departments', departments.length,
                        Icons.business_outlined),
                    _metric('Roles', roles.length, Icons.badge_outlined),
                    _metric('Projects', appState.remoteProjects.length,
                        Icons.apartment),
                    _metric('Employees assigned to projects', assignedStaff,
                        Icons.assignment_ind_outlined),
                    _metric('Employees without project allocation',
                        unassignedStaff, Icons.person_search_outlined),
                    _metric('Assigned to multiple projects', multiProjectStaff,
                        Icons.hub_outlined),
                  ],
                ),
                const SizedBox(height: 24),
                Text('Department distribution',
                    style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 8),
                if (departments.isEmpty)
                  const Text('No employee department data available.')
                else
                  _distribution(departments),
                const SizedBox(height: 24),
                Text('Role distribution',
                    style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 8),
                if (roles.isEmpty)
                  const Text('No employee role data available.')
                else
                  _distribution(roles),
                const SizedBox(height: 24),
                Text('Project allocation summary',
                    style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 8),
                if (appState.remoteProjects.isEmpty)
                  const Text('No project records available.')
                else
                  for (final project in appState.remoteProjects)
                    Builder(builder: (context) {
                      final id = project['id']?.toString() ?? '';
                      final name = project['name']?.toString() ?? id;
                      final ids = projectUsers[id] ?? <String>{};
                      final names = staff
                          .where((u) => ids.contains(u.id))
                          .map((u) => u.fullName)
                          .toList();
                      return Card(
                        child: ExpansionTile(
                          title: Text(name,
                              style:
                                  const TextStyle(fontWeight: FontWeight.w700)),
                          subtitle: Text('${ids.length} assigned employee(s)'),
                          childrenPadding:
                              const EdgeInsets.fromLTRB(16, 0, 16, 16),
                          children: [
                            if (assignmentFailures.contains(id))
                              const Align(
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  'Assignment information could not be loaded.',
                                  style: TextStyle(color: Colors.red),
                                ),
                              )
                            else if (names.isEmpty)
                              const Align(
                                alignment: Alignment.centerLeft,
                                child: Text('No employees assigned.'),
                              )
                            else
                              for (final name in names)
                                Align(
                                  alignment: Alignment.centerLeft,
                                  child: Padding(
                                    padding:
                                        const EdgeInsets.symmetric(vertical: 3),
                                    child: Text('• $name'),
                                  ),
                                ),
                          ],
                        ),
                      );
                    }),
                const SizedBox(height: 20),
                const Text(
                  'Reporting notes: employee totals exclude client accounts. Project allocation is based on the project assignment API and counts unique employees across projects. An employee assigned to multiple projects is counted once in the overall assigned-employee total. These reports do not represent attendance, working hours, leave balances, payroll or salary information because those records are not provided by the current backend.',
                  style: TextStyle(color: Colors.grey, fontSize: 12),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _metric(String label, int value, IconData icon) => Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Icon(icon, size: 20),
              Text('$value',
                  style: const TextStyle(
                      fontSize: 19, fontWeight: FontWeight.bold)),
              Text(label, style: const TextStyle(fontSize: 11)),
            ],
          ),
        ),
      );

  Widget _distribution(Map<String, int> data) {
    final sorted = data.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final maxValue = sorted.first.value;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          children: [
            for (final entry in sorted)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 7),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(child: Text(entry.key)),
                        Text('${entry.value}',
                            style:
                                const TextStyle(fontWeight: FontWeight.w700)),
                      ],
                    ),
                    const SizedBox(height: 5),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: entry.value / maxValue,
                        minHeight: 9,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
