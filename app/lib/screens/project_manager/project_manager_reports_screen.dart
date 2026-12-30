import 'package:flutter/material.dart';

import '../../core/theme_toggle_button.dart';
import '../../data/app_state.dart';

class ProjectManagerReportsScreen extends StatefulWidget {
  const ProjectManagerReportsScreen({super.key});

  @override
  State<ProjectManagerReportsScreen> createState() =>
      _ProjectManagerReportsScreenState();
}

class _ProjectManagerReportsScreenState
    extends State<ProjectManagerReportsScreen> {
  bool loading = false;
  String? loadError;

  @override
  void initState() {
    super.initState();
    _loadReports();
  }

  Future<void> _loadReports() async {
    if (loading) return;
    setState(() {
      loading = true;
      loadError = null;
    });

    try {
      await Future.wait([
        appState.refreshProjectsRemote(),
        appState.refreshTasksRemote(),
      ]);
      if (!mounted) return;

      final projects = List<Map<String, dynamic>>.from(appState.remoteProjects);
      for (final project in projects) {
        final id = project['id']?.toString() ?? '';
        if (id.isEmpty) continue;
        await Future.wait([
          appState.refreshProjectStagesRemote(id),
          appState.refreshQualityRemote(id),
          appState.refreshLabourRemote(id),
        ]);
        if (!mounted) return;
      }

      final failed = appState.projectsError != null ||
          appState.tasksError != null ||
          projects.any((p) {
            final id = p['id']?.toString() ?? '';
            return appState.projectStagesErrors[id] != null ||
                appState.qualityErrors[id] != null ||
                appState.labourErrors[id] != null;
          });
      if (mounted && failed) {
        loadError =
            'Some report data could not be loaded. Available figures are shown; refresh after checking permissions and backend connectivity.';
      }
    } catch (e) {
      if (mounted) {
        loadError = 'Unable to load project reports: $e';
      }
    } finally {
      if (mounted) {
        setState(() => loading = false);
      }
    }
  }

  int _int(dynamic value) => int.tryParse(value?.toString() ?? '') ?? 0;

  List<Map<String, dynamic>> _tasksFor(Map<String, dynamic> project) {
    final id = project['id']?.toString() ?? '';
    final name = project['name']?.toString() ?? '';
    return appState.remoteTasks.where((task) {
      final reference = task['project']?.toString().trim() ?? '';
      return reference == id || reference == name;
    }).toList();
  }

  int _averageProgress(List<Map<String, dynamic>> stages) {
    if (stages.isEmpty) return 0;
    return (stages.fold<int>(0, (sum, stage) => sum + _int(stage['progress'])) /
            stages.length)
        .round();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Project Reports & Analytics'),
        actions: [
          IconButton(
            tooltip: 'Refresh reports',
            onPressed: loading ? null : _loadReports,
            icon: const Icon(Icons.refresh),
          ),
          const KnrThemeToggleButton(),
        ],
      ),
      body: AnimatedBuilder(
        animation: appState,
        builder: (context, _) {
          final projects = appState.remoteProjects;
          final allStages = appState.remoteProjectStages.values
              .expand((rows) => rows)
              .toList();
          final allTasks = appState.remoteTasks;
          final completedTasks =
              allTasks.where((task) => task['done'] == true).length;
          final openTasks = allTasks.length - completedTasks;
          final incidents = appState.remoteQualityRecords.values.fold<int>(
              0, (sum, records) => sum + (records['incidents']?.length ?? 0));
          final snags = appState.remoteQualityRecords.values.fold<int>(
              0, (sum, records) => sum + (records['snags']?.length ?? 0));
          final labour = appState.remoteLabourRecords.values
              .expand((rows) => rows)
              .toList();
          final workerDays =
              labour.fold<int>(0, (sum, row) => sum + _int(row['workerCount']));
          final averageProgress = _averageProgress(allStages);

          return RefreshIndicator(
            onRefresh: _loadReports,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              children: [
                if (loading) const LinearProgressIndicator(),
                if (loadError != null)
                  Card(
                    child: ListTile(
                      leading: const Icon(Icons.info_outline),
                      title: Text(loadError!),
                      trailing: IconButton(
                        tooltip: 'Retry report loading',
                        onPressed: loading ? null : _loadReports,
                        icon: const Icon(Icons.refresh),
                      ),
                    ),
                  ),
                Text('Execution overview',
                    style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 12),
                GridView.count(
                  crossAxisCount:
                      MediaQuery.of(context).size.width > 650 ? 4 : 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                  childAspectRatio: 1.65,
                  children: [
                    _metric('Projects', '${projects.length}', Icons.apartment),
                    _metric('Average stage progress', '$averageProgress%',
                        Icons.trending_up),
                    _metric('Total stages', '${allStages.length}',
                        Icons.account_tree_outlined),
                    _metric(
                        'Tasks completed', '$completedTasks', Icons.task_alt),
                    _metric(
                        'Tasks pending', '$openTasks', Icons.pending_actions),
                    _metric('Safety incidents', '$incidents',
                        Icons.health_and_safety_outlined),
                    _metric(
                        'Open snag records', '$snags', Icons.build_outlined),
                    _metric('Recorded worker-days', '$workerDays',
                        Icons.groups_outlined),
                  ],
                ),
                const SizedBox(height: 24),
                Text('Project execution details',
                    style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 8),
                if (projects.isEmpty && !loading)
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Text('No project records are available.'),
                    ),
                  ),
                for (final project in projects)
                  Builder(builder: (context) {
                    final id = project['id']?.toString() ?? '';
                    final name = project['name']?.toString() ?? id;
                    final stages = appState.remoteProjectStages[id] ?? const [];
                    final tasks = _tasksFor(project);
                    final done =
                        tasks.where((task) => task['done'] == true).length;
                    final records =
                        appState.remoteQualityRecords[id] ?? const {};
                    final labourRows =
                        appState.remoteLabourRecords[id] ?? const [];
                    final workers = labourRows.fold<int>(
                        0, (sum, row) => sum + _int(row['workerCount']));
                    final progress = _averageProgress(stages);
                    final issue = appState.projectStagesErrors[id] ??
                        appState.qualityErrors[id] ??
                        appState.labourErrors[id];

                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: ExpansionTile(
                        title: Text(name,
                            style:
                                const TextStyle(fontWeight: FontWeight.w700)),
                        subtitle: Text(
                          '${project['status'] ?? 'Status unavailable'} • Stage progress $progress%',
                        ),
                        childrenPadding:
                            const EdgeInsets.fromLTRB(16, 0, 16, 16),
                        children: [
                          if (issue != null)
                            Align(
                              alignment: Alignment.centerLeft,
                              child: Text(issue,
                                  style: const TextStyle(color: Colors.red)),
                            ),
                          _detail('Stages recorded', '${stages.length}'),
                          _detail('Average stage progress', '$progress%'),
                          _detail('Tasks recorded', '${tasks.length}'),
                          _detail('Tasks completed', '$done'),
                          _detail('Tasks pending', '${tasks.length - done}'),
                          _detail('Cube tests',
                              '${records['cube-tests']?.length ?? 0}'),
                          _detail('Material certificates',
                              '${records['certificates']?.length ?? 0}'),
                          _detail('Leak tests',
                              '${records['leak-tests']?.length ?? 0}'),
                          _detail('Safety incidents',
                              '${records['incidents']?.length ?? 0}'),
                          _detail('Snag records',
                              '${records['snags']?.length ?? 0}'),
                          _detail('Labour entries', '${labourRows.length}'),
                          _detail('Recorded worker-days', '$workers'),
                        ],
                      ),
                    );
                  }),
                const SizedBox(height: 20),
                const Text(
                  'Reporting notes: stage progress is the average of recorded stage percentages. Worker-days are calculated by summing worker counts from daily labour summaries. Task counts are associated only when the task project field exactly matches the project ID or name; tasks without a matching reference are not assigned to a project in this report. These are operational summaries, not audited completion or attendance figures.',
                  style: TextStyle(color: Colors.grey, fontSize: 12),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _metric(String label, String value, IconData icon) => Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Icon(icon, size: 20),
              Text(value,
                  style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.bold)),
              Text(label, style: const TextStyle(fontSize: 11)),
            ],
          ),
        ),
      );

  Widget _detail(String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Expanded(child: Text(label)),
            Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
          ],
        ),
      );
}
