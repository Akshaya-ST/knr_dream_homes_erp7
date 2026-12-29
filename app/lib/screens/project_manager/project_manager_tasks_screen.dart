import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../data/app_state.dart';
import '../../data/api_client.dart';
import '../widgets/common.dart';
import '../widgets/task_comments_dialog.dart';
import '../widgets/task_progress_dialog.dart';
import '../widgets/task_worklog_dialog.dart';
import '../widgets/employee_performance_dialog.dart';
import '../widgets/task_dependencies_dialog.dart';
import 'project_worklog_report_dialog.dart';

class ProjectManagerTasksScreen extends StatefulWidget {
  const ProjectManagerTasksScreen({super.key});

  @override
  State<ProjectManagerTasksScreen> createState() =>
      _ProjectManagerTasksScreenState();
}

class _ProjectManagerTasksScreenState extends State<ProjectManagerTasksScreen> {
  @override
  void initState() {
    super.initState();
    appState.refreshTasksRemote();
    appState.refreshProjectsRemote();
  }

  String _dateLabel(dynamic value) {
    if (value == null) return 'No due date';
    final parsed = DateTime.tryParse(value.toString());
    if (parsed == null) return value.toString();
    return '${parsed.day.toString().padLeft(2, '0')}/'
        '${parsed.month.toString().padLeft(2, '0')}/${parsed.year}';
  }

  String _projectLabel(dynamic projectId) {
    final id = projectId?.toString() ?? '';
    if (id.isEmpty) return 'Legacy task (no linked project)';
    for (final project in appState.remoteProjects) {
      if (project['id']?.toString() == id) {
        return project['name']?.toString() ?? id;
      }
    }
    return id;
  }

  Future<void> _editTask(Map<String, dynamic> task) async {
    final rawId = task['id'];
    final id = rawId is int ? rawId : int.tryParse(rawId?.toString() ?? '');
    if (id == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('This task has an invalid ID.')),
      );
      return;
    }
    if ((task['projectId']?.toString() ?? '').isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content:
                Text('Link this legacy task to a project before editing it.')),
      );
      return;
    }

    final assigneeController = TextEditingController(
      text: task['assignedTo']?.toString() ?? '',
    );
    final parsedDate = DateTime.tryParse(task['dueDate']?.toString() ?? '');
    DateTime selectedDate =
        parsedDate ?? DateTime.now().add(const Duration(days: 2));

    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Update task assignment'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Task: ${task['title'] ?? 'Untitled task'}'),
                const SizedBox(height: 14),
                TextField(
                  controller: assigneeController,
                  decoration: const InputDecoration(
                    labelText: 'Assigned user account ID',
                    helperText:
                        'Enter the account ID (for example, USR-123). The user must already be assigned to this project.',
                  ),
                ),
                const SizedBox(height: 14),
                const Text('Due date'),
                const SizedBox(height: 6),
                OutlinedButton.icon(
                  icon: const Icon(Icons.calendar_month_outlined),
                  label: Text(_dateLabel(selectedDate.toIso8601String())),
                  onPressed: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: selectedDate,
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2100),
                    );
                    if (picked != null) {
                      setDialogState(() => selectedDate = picked);
                    }
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('CANCEL'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('SAVE'),
            ),
          ],
        ),
      ),
    );

    if (result == true) {
      final assignee = assigneeController.text.trim();
      if (assignee.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Enter an employee ID.')),
        );
      } else {
        final error = await appState.updateTaskRemote(
          taskId: id,
          assignedTo: assignee,
          dueDate: selectedDate,
        );
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text(error ?? 'Task assignment and deadline updated.')),
        );
      }
    }
    assigneeController.dispose();
  }

  Future<void> _reviewTask(Map<String, dynamic> task, String decision) async {
    final id = int.tryParse(task['id']?.toString() ?? '');
    if (id == null) return;
    final controller = TextEditingController();
    final remarks = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(decision == 'APPROVED' ? 'Approve task' : 'Reject task'),
        content: TextField(
          controller: controller,
          maxLength: 2000,
          minLines: 2,
          maxLines: 4,
          decoration: InputDecoration(
            labelText: decision == 'REJECTED'
                ? 'Rejection remarks (required)'
                : 'Remarks (optional)',
            border: const OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('CANCEL')),
          FilledButton(
              onPressed: () =>
                  Navigator.pop(dialogContext, controller.text.trim()),
              child: Text(decision)),
        ],
      ),
    );
    controller.dispose();
    if (remarks == null) return;
    if (decision == 'REJECTED' && remarks.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Rejection remarks are required.')),
      );
      return;
    }
    try {
      await appState.api.reviewTask(id, decision, remarks);
      await appState.refreshTasksRemote();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Task ${decision.toLowerCase()} successfully.')),
      );
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Unable to submit the task review.')),
        );
      }
    }
  }

  Future<void> _toggleTask(Map<String, dynamic> task, bool done) async {
    final rawId = task['id'];
    final id = rawId is int ? rawId : int.tryParse(rawId?.toString() ?? '');
    if (id == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('This task has an invalid ID.')),
      );
      return;
    }
    final error = await appState.setTaskDoneRemote(id, done);
    if (!mounted) return;
    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: const KnrHeader(
        title: 'Project Manager • Tasks',
        showBack: true,
      ),
      body: AnimatedBuilder(
        animation: appState,
        builder: (context, _) {
          if (appState.tasksLoading && appState.remoteTasks.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }
          if (appState.tasksError != null && appState.remoteTasks.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(appState.tasksError!, textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: appState.refreshTasksRemote,
                      child: const Text('RETRY'),
                    ),
                  ],
                ),
              ),
            );
          }
          if (appState.remoteTasks.isEmpty) {
            return RefreshIndicator(
              onRefresh: appState.refreshTasksRemote,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: [
                  const SizedBox(height: 180),
                  const Icon(Icons.task_alt, size: 44, color: KnrColors.muted),
                  const SizedBox(height: 12),
                  const Center(child: Text('No tasks found in the database.')),
                  const SizedBox(height: 18),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        OutlinedButton.icon(
                          onPressed: () => showDialog<void>(
                            context: context,
                            builder: (_) => const ProjectWorklogReportDialog(),
                          ),
                          icon: const Icon(Icons.analytics_outlined),
                          label: const Text('PROJECT LABOUR-HOUR REPORT'),
                        ),
                        OutlinedButton.icon(
                          onPressed: () => showDialog<void>(
                            context: context,
                            builder: (_) => const EmployeePerformanceDialog(managerView: true),
                          ),
                          icon: const Icon(Icons.insights_outlined),
                          label: const Text('EMPLOYEE PERFORMANCE'),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }
          return RefreshIndicator(
            onRefresh: appState.refreshTasksRemote,
            child: ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              itemCount: appState.remoteTasks.length + 2,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                if (index == 0) {
                  return Card(
                    elevation: 0,
                    child: ListTile(
                      leading: const Icon(Icons.assessment_outlined),
                      title: const Text('Project labour-hour report'),
                      subtitle: const Text('Review recorded hours by employee and task'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => showDialog<void>(
                        context: context,
                        builder: (_) => const ProjectWorklogReportDialog(),
                      ),
                    ),
                  );
                }
                if (index == 1) {
                  return Card(
                    elevation: 0,
                    child: ListTile(
                      leading: const Icon(Icons.insights_outlined),
                      title: const Text('Employee performance dashboard'),
                      subtitle: const Text('Review task completion, workload, progress and hours'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => showDialog<void>(
                        context: context,
                        builder: (_) => const EmployeePerformanceDialog(managerView: true),
                      ),
                    ),
                  );
                }
                final task = appState.remoteTasks[index - 2];
                final done = task['done'] == true;
                final title = task['title']?.toString() ?? 'Untitled task';
                final description = task['project']?.toString() ?? '';
                return Card(
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                    side: const BorderSide(color: KnrColors.border),
                  ),
                  child: CheckboxListTile(
                    value: done,
                    onChanged: done
                        ? (value) => _toggleTask(task, value ?? false)
                        : null,
                    controlAffinity: ListTileControlAffinity.leading,
                    title: Text(
                      title,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        decoration: done ? TextDecoration.lineThrough : null,
                      ),
                    ),
                    subtitle: Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Project: ${_projectLabel(task['projectId'])}\n'
                            '${description.isEmpty ? 'No description' : description}\n'
                            'Assigned to: ${task['assignedTo'] ?? 'Unassigned'}'
                            ' • Due: ${_dateLabel(task['dueDate'])}',
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: LinearProgressIndicator(
                                  value: ((task['progressPercent'] as num?)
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
                    ),
                    secondary: Wrap(
                      spacing: 0,
                      runSpacing: 0,
                      children: [
                        IconButton(
                          tooltip: 'View task worklogs',
                          icon: const Icon(Icons.schedule_outlined),
                          onPressed: (task['projectId']?.toString() ?? '').isEmpty
                              ? null
                              : () => showDialog<void>(
                                    context: context,
                                    builder: (_) => TaskWorklogDialog(
                                      task: task,
                                      allowCreate: false,
                                    ),
                                  ),
                        ),
                        IconButton(
                          tooltip: 'View progress history',
                          icon: const Icon(Icons.timeline_outlined),
                          onPressed:
                              (task['projectId']?.toString() ?? '').isEmpty
                                  ? null
                                  : () async {
                                      await showDialog<bool>(
                                        context: context,
                                        builder: (_) => TaskProgressDialog(
                                            task: task, allowUpdate: false),
                                      );
                                      await appState.refreshTasksRemote();
                                    },
                        ),
                        if (task['approvalStatus'] == 'PENDING_REVIEW') ...[
                          IconButton(
                            tooltip: 'Approve task',
                            icon: const Icon(Icons.check_circle_outline,
                                color: Colors.green),
                            onPressed: () => _reviewTask(task, 'APPROVED'),
                          ),
                          IconButton(
                            tooltip: 'Reject task',
                            icon: const Icon(Icons.cancel_outlined,
                                color: Colors.red),
                            onPressed: () => _reviewTask(task, 'REJECTED'),
                          ),
                        ] else
                          Tooltip(
                            message:
                                'Review status: ${task['approvalStatus'] ?? 'NOT_SUBMITTED'}',
                            child:
                                const Icon(Icons.fact_check_outlined, size: 20),
                          ),
                        IconButton(
                          tooltip: 'Task discussion',
                          icon: const Icon(Icons.forum_outlined),
                          onPressed:
                              (task['projectId']?.toString() ?? '').isEmpty
                                  ? null
                                  : () => showDialog<void>(
                                        context: context,
                                        builder: (_) =>
                                            TaskCommentsDialog(task: task),
                                      ),
                        ),
                        IconButton(
                          tooltip: 'Manage task dependencies',
                          icon: const Icon(Icons.account_tree_outlined),
                          onPressed: (task['projectId']?.toString() ?? '').isEmpty
                              ? null
                              : () => showDialog<void>(
                                    context: context,
                                    builder: (_) => TaskDependenciesDialog(
                                      task: task,
                                      managerView: true,
                                    ),
                                  ),
                        ),
                        IconButton(
                          tooltip: 'Reassign task / change deadline',
                          icon: const Icon(Icons.edit_outlined),
                          onPressed: () => _editTask(task),
                        ),
                      ],
                    ),
                    activeColor: KnrColors.green,
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
