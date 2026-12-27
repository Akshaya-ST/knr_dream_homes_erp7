import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../data/app_state.dart';
import '../widgets/common.dart';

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
      if (project['id']?.toString() == id) return project['name']?.toString() ?? id;
    }
    return id;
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
                children: const [
                  SizedBox(height: 180),
                  Icon(Icons.task_alt, size: 44, color: KnrColors.muted),
                  SizedBox(height: 12),
                  Center(child: Text('No tasks found in the database.')),
                ],
              ),
            );
          }
          return RefreshIndicator(
            onRefresh: appState.refreshTasksRemote,
            child: ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              itemCount: appState.remoteTasks.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final task = appState.remoteTasks[index];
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
                    onChanged: (value) => _toggleTask(task, value ?? false),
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
                      child: Text(
                        'Project: ${_projectLabel(task['projectId'])}\n'
                        '${description.isEmpty ? 'No description' : description}\n'
                        'Assigned to: ${task['assignedTo'] ?? 'Unassigned'}'
                        ' • Due: ${_dateLabel(task['dueDate'])}',
                      ),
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
