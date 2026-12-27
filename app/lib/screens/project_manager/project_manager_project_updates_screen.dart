import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../data/app_state.dart';
import '../widgets/common.dart';
import 'project_manager_update_details_screen.dart';

class ProjectManagerProjectUpdatesScreen extends StatefulWidget {
  const ProjectManagerProjectUpdatesScreen({super.key});

  @override
  State<ProjectManagerProjectUpdatesScreen> createState() =>
      _ProjectManagerProjectUpdatesScreenState();
}

class _ProjectManagerProjectUpdatesScreenState
    extends State<ProjectManagerProjectUpdatesScreen> {
  List<Map<String, dynamic>> _projects = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadUpdates();
  }

  Future<void> _loadUpdates() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await appState.refreshProjectsRemote();
      final userId = appState.currentUser?.id;
      if (userId == null) throw Exception('Please sign in again.');
      final assigned = <Map<String, dynamic>>[];
      for (final project in appState.remoteProjects) {
        final id = project['id']?.toString();
        if (id == null || id.isEmpty) continue;
        final assignments = await appState.api.listProjectAssignments(id);
        if (assignments.any((a) => a['userId']?.toString() == userId)) {
          assigned.add(project);
          await appState.refreshProjectStagesRemote(id);
        }
      }
      if (!mounted) return;
      setState(() => _projects = assigned);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: const KnrHeader(
        title: 'Project Manager • Project Updates',
        showBack: true,
      ),
      body: ListenableBuilder(
        listenable: appState,
        builder: (context, _) => RefreshIndicator(
          onRefresh: _loadUpdates,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            children: [
              const Text(
                'LIVE PROJECT PROGRESS',
                style: TextStyle(
                  color: KnrColors.primary,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.8,
                ),
              ),
              const SizedBox(height: 12),
              if (_loading)
                const Padding(
                  padding: EdgeInsets.all(28),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (_error != null)
                Column(
                  children: [
                    Text(_error!, style: const TextStyle(color: KnrColors.red)),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: _loadUpdates,
                      icon: const Icon(Icons.refresh),
                      label: const Text('RETRY'),
                    ),
                  ],
                )
              else if (_projects.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Text(
                    'There are no projects assigned to this user.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.black54),
                  ),
                )
              else
                ..._projects.map((project) {
                  final id = project['id']?.toString() ?? '';
                  final stages = appState.remoteProjectStages[id] ?? const [];
                  final count = stages.length;
                  final total = stages.fold<int>(
                    0,
                    (sum, stage) =>
                        sum + ((stage['progress'] as num?)?.toInt() ?? 0),
                  );
                  final average = count == 0 ? 0 : (total / count).round();
                  final completed = stages
                      .where(
                        (stage) =>
                            ((stage['progress'] as num?)?.toInt() ?? 0) >= 100,
                      )
                      .length;
                  return Card(
                    elevation: 0,
                    margin: const EdgeInsets.only(bottom: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: const BorderSide(color: KnrColors.border),
                    ),
                    child: ListTile(
                      leading: const Icon(Icons.track_changes,
                          color: KnrColors.primary),
                      title: Text(
                        '${project['id']} — ${project['name'] ?? 'Project'}',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                                '$average% overall stage progress • $completed/$count stages completed'),
                            const SizedBox(height: 7),
                            LinearProgressIndicator(value: average / 100),
                            const SizedBox(height: 5),
                            Text('${project['status'] ?? 'Status not set'}'),
                          ],
                        ),
                      ),
                      isThreeLine: true,
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              const ProjectManagerUpdateDetailsScreen(),
                        ),
                      ),
                    ),
                  );
                }),
            ],
          ),
        ),
      ),
    );
  }
}
