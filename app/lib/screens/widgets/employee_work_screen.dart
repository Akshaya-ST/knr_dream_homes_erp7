import 'package:flutter/material.dart';

import '../../data/app_state.dart';
import '../../data/api_client.dart';
import 'common.dart';
import 'task_comments_dialog.dart';
import 'task_progress_dialog.dart';
import 'task_worklog_dialog.dart';
import 'employee_timesheet_dialog.dart';
import 'employee_performance_dialog.dart';
import 'task_dependencies_dialog.dart';
import '../client/client_project_detail_screen.dart';

class EmployeeWorkScreen extends StatefulWidget {
  const EmployeeWorkScreen({super.key, required this.title});

  final String title;

  @override
  State<EmployeeWorkScreen> createState() => _EmployeeWorkScreenState();
}

class _EmployeeWorkScreenState extends State<EmployeeWorkScreen> {
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _projects = [];
  List<Map<String, dynamic>> _tasks = [];
  final Set<int> _updatingTaskIds = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait([
        appState.api.listMyProjects(),
        appState.api.listTasks(),
      ]);
      final projects = results[0];
      final tasks = results[1];
      final enrichedTasks = await Future.wait(tasks.map((task) async {
        final id = int.tryParse(task['id']?.toString() ?? '');
        if (id == null || (task['projectId']?.toString() ?? '').isEmpty) {
          return {...task, '_dependencyBlocked': false, '_blockedBy': <String>[]};
        }
        try {
          final dependencyResult = await appState.api.listTaskDependencies(id);
          final dependencies = (dependencyResult['items'] as List? ?? [])
              .whereType<Map<String, dynamic>>()
              .where((dependency) => dependency['blocked'] == true)
              .toList();
          return {
            ...task,
            '_dependencyBlocked': dependencies.isNotEmpty,
            '_blockedBy': dependencies
                .map((dependency) => dependency['dependsOnTitle']?.toString() ?? 'Prerequisite task')
                .toList(),
          };
        } catch (_) {
          return {...task, '_dependencyBlocked': false, '_blockedBy': <String>[]};
        }
      }));

      final enrichedProjects = await Future.wait(projects.map((project) async {
        final id = project['id']?.toString();
        if (id == null || id.isEmpty) {
          return {
            ...project,
            '_stages': <Map<String, dynamic>>[],
            '_progress': 0.0
          };
        }
        try {
          final stages = await appState.api.listProjectStages(id);
          final values = stages
              .map((stage) => (stage['progress'] as num?)?.toDouble())
              .whereType<double>()
              .toList();
          final progress = values.isEmpty
              ? 0.0
              : values.reduce((a, b) => a + b) / values.length;
          return {...project, '_stages': stages, '_progress': progress};
        } on ApiException {
          return {
            ...project,
            '_stages': <Map<String, dynamic>>[],
            '_progress': 0.0
          };
        }
      }));

      if (!mounted) return;
      setState(() {
        _projects = enrichedProjects;
        _tasks = enrichedTasks;
      });
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error =
            'Unable to load your assigned work. Check the backend connection.');
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _submitTaskForReview(Map<String, dynamic> task) async {
    final id = int.tryParse(task['id']?.toString() ?? '');
    if (id == null) return;
    setState(() => _updatingTaskIds.add(id));
    try {
      final updated = await appState.api.submitTaskForReview(id);
      if (!mounted) return;
      setState(() {
        final index =
            _tasks.indexWhere((item) => item['id'].toString() == id.toString());
        if (index >= 0) _tasks[index] = updated;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Task submitted for manager review.')),
      );
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Unable to submit the task for review.')),
        );
      }
    } finally {
      if (mounted) setState(() => _updatingTaskIds.remove(id));
    }
  }

  String _dateLabel(dynamic value) {
    final date = DateTime.tryParse(value?.toString() ?? '');
    if (date == null) return 'No deadline';
    return 'Due ${date.toLocal().year.toString().padLeft(4, '0')}-'
        '${date.toLocal().month.toString().padLeft(2, '0')}-'
        '${date.toLocal().day.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: KnrHeader(title: widget.title, showBack: true),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(_error!, textAlign: TextAlign.center),
                        const SizedBox(height: 12),
                        FilledButton.icon(
                          onPressed: _load,
                          icon: const Icon(Icons.refresh),
                          label: const Text('Retry'),
                        ),
                      ],
                    ),
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      Wrap(
                        alignment: WrapAlignment.end,
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          OutlinedButton.icon(
                            onPressed: () => showDialog<void>(
                              context: context,
                              builder: (_) => const EmployeeTimesheetDialog(),
                            ),
                            icon: const Icon(Icons.receipt_long_outlined),
                            label: const Text('MY TIMESHEET'),
                          ),
                          OutlinedButton.icon(
                            onPressed: () => showDialog<void>(
                              context: context,
                              builder: (_) => const EmployeePerformanceDialog(managerView: false),
                            ),
                            icon: const Icon(Icons.insights_outlined),
                            label: const Text('MY PERFORMANCE'),
                          ),
                        ],
                      ),
                      Text('MY PROJECTS',
                          style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: 8),
                      if (_projects.isEmpty)
                        const Card(
                            child: Padding(
                          padding: EdgeInsets.all(16),
                          child: Text(
                              'No projects are currently assigned to your account.'),
                        )),
                      ..._projects.map((project) {
                        final progress =
                            (project['_progress'] as num?)?.toDouble() ?? 0;
                        final stages = (project['_stages']
                                as List<Map<String, dynamic>>?) ??
                            [];
                        return Card(
                          child: ExpansionTile(
                            leading: const Icon(Icons.apartment_outlined),
                            title:
                                Text(project['name']?.toString() ?? 'Project'),
                            subtitle: Text(
                                '${project['id'] ?? ''} • ${project['status'] ?? 'Status unavailable'}'),
                            childrenPadding:
                                const EdgeInsets.fromLTRB(16, 0, 16, 16),
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text('Average stage progress'),
                                  Text('${progress.toStringAsFixed(0)}%'),
                                ],
                              ),
                              const SizedBox(height: 6),
                              LinearProgressIndicator(
                                  value: (progress / 100)
                                      .clamp(0.0, 1.0)
                                      .toDouble()),
                              if (project['targetDate'] != null)
                                Align(
                                  alignment: Alignment.centerLeft,
                                  child: Padding(
                                    padding: const EdgeInsets.only(top: 8),
                                    child: Text(
                                        'Target date: ${_dateLabel(project['targetDate']).replaceFirst('Due ', '')}'),
                                  ),
                                ),
                              Align(
                                alignment: Alignment.centerLeft,
                                child: OutlinedButton.icon(
                                  onPressed: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => ClientProjectDetailScreen(
                                        project: project,
                                      ),
                                    ),
                                  ),
                                  icon: const Icon(Icons.folder_open_outlined),
                                  label: const Text('Documents & Messages'),
                                ),
                              ),
                              if (stages.isNotEmpty) ...[
                                const Divider(height: 20),
                                ...stages.map((stage) => ListTile(
                                      dense: true,
                                      contentPadding: EdgeInsets.zero,
                                      title: Text(stage['name']?.toString() ??
                                          'Stage ${stage['stageNumber'] ?? ''}'),
                                      subtitle: Text(
                                          '${stage['progress'] ?? 0}% complete'),
                                    )),
                              ],
                            ],
                          ),
                        );
                      }),
                      const SizedBox(height: 20),
                      Text('MY ASSIGNED TASKS',
                          style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: 8),
                      if (_tasks.isEmpty)
                        const Card(
                            child: Padding(
                          padding: EdgeInsets.all(16),
                          child:
                              Text('No tasks are currently assigned to you.'),
                        )),
                      ..._tasks.map((task) {
                        final id = int.tryParse(task['id']?.toString() ?? '');
                        final done = task['done'] == true;
                        final updating =
                            id != null && _updatingTaskIds.contains(id);
                        final reviewStatus =
                            task['approvalStatus']?.toString() ??
                                'NOT_SUBMITTED';
                        return Card(
                          child: ListTile(
                            leading: Icon(
                                done
                                    ? Icons.task_alt
                                    : Icons.assignment_outlined,
                                color: done ? Colors.green : null),
                            title: Text(task['title']?.toString() ?? 'Task'),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text([
                                  if ((task['project']?.toString() ?? '')
                                      .isNotEmpty)
                                    task['project'].toString(),
                                  _dateLabel(task['dueDate']),
                                  done
                                      ? 'Approved and completed'
                                      : reviewStatus.replaceAll('_', ' '),
                                  if ((task['reviewRemarks']?.toString() ?? '')
                                      .isNotEmpty)
                                    'Manager remarks: ${task['reviewRemarks']}',
                                  if (task['_dependencyBlocked'] == true)
                                    'BLOCKED • Waiting for: ${(task['_blockedBy'] as List? ?? []).join(', ')}',
                                ].join(' • ')),
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    Expanded(
                                      child: LinearProgressIndicator(
                                        value:
                                            ((task['progressPercent'] as num?)
                                                        ?.toDouble() ??
                                                    0) /
                                                100,
                                        minHeight: 6,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Text('${task['progressPercent'] ?? 0}%'),
                                  ],
                                ),
                              ],
                            ),
                            trailing: Wrap(
                              spacing: 4,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                if (!done && reviewStatus != 'PENDING_REVIEW')
                                  IconButton(
                                    tooltip: 'Record work time',
                                    icon: const Icon(Icons.schedule_outlined),
                                    onPressed: id == null ||
                                            updating ||
                                            (task['projectId']?.toString() ?? '').isEmpty
                                        ? null
                                        : () async {
                                            final changed = await showDialog<bool>(
                                              context: context,
                                              builder: (_) => TaskWorklogDialog(
                                                task: task,
                                                allowCreate: true,
                                              ),
                                            );
                                            if (changed == true && mounted) await _load();
                                          },
                                  ),
                                if (!done && reviewStatus != 'PENDING_REVIEW')
                                  IconButton(
                                    tooltip: 'Update task progress',
                                    icon: const Icon(Icons.trending_up),
                                    onPressed: id == null ||
                                            updating ||
                                            (task['projectId']?.toString() ??
                                                    '')
                                                .isEmpty
                                        ? null
                                        : () async {
                                            final changed =
                                                await showDialog<bool>(
                                              context: context,
                                              builder: (_) =>
                                                  TaskProgressDialog(
                                                      task: task,
                                                      allowUpdate: true),
                                            );
                                            if (changed == true && mounted) {
                                              await _load();
                                            }
                                          },
                                  ),
                                IconButton(
                                  tooltip: 'Progress history',
                                  icon: const Icon(Icons.timeline_outlined),
                                  onPressed: id == null ||
                                          (task['projectId']?.toString() ?? '')
                                              .isEmpty
                                      ? null
                                      : () => showDialog<void>(
                                            context: context,
                                            builder: (_) => TaskProgressDialog(
                                                task: task, allowUpdate: false),
                                          ),
                                ),
                                IconButton(
                                  tooltip: 'View prerequisite tasks',
                                  icon: const Icon(Icons.account_tree_outlined),
                                  onPressed: id == null ||
                                          (task['projectId']?.toString() ?? '').isEmpty
                                      ? null
                                      : () => showDialog<void>(
                                            context: context,
                                            builder: (_) => TaskDependenciesDialog(
                                              task: task,
                                              managerView: false,
                                            ),
                                          ),
                                ),
                                IconButton(
                                  tooltip: 'Task discussion',
                                  icon: const Icon(Icons.forum_outlined),
                                  onPressed: id == null ||
                                          (task['projectId']?.toString() ?? '')
                                              .isEmpty
                                      ? null
                                      : () => showDialog<void>(
                                            context: context,
                                            builder: (_) =>
                                                TaskCommentsDialog(task: task),
                                          ),
                                ),
                                if (!done && reviewStatus != 'PENDING_REVIEW')
                                  updating
                                      ? const SizedBox(
                                          width: 20,
                                          height: 20,
                                          child: CircularProgressIndicator(
                                              strokeWidth: 2))
                                      : TextButton(
                                          onPressed: id == null ||
                                                  task['_dependencyBlocked'] == true
                                              ? null
                                              : () => _submitTaskForReview(task),
                                          child: Text(reviewStatus == 'REJECTED'
                                              ? 'RESUBMIT'
                                              : 'SUBMIT FOR REVIEW'),
                                        ),
                                if (reviewStatus == 'PENDING_REVIEW')
                                  const Chip(label: Text('Awaiting review')),
                              ],
                            ),
                          ),
                        );
                      }),
                    ],
                  ),
                ),
    );
  }
}
