import 'package:flutter/material.dart';

import '../../data/app_state.dart';
import '../widgets/common.dart';

class ClientProjectUpdatesScreen extends StatefulWidget {
  const ClientProjectUpdatesScreen({super.key});

  @override
  State<ClientProjectUpdatesScreen> createState() =>
      _ClientProjectUpdatesScreenState();
}

class _ClientProjectUpdatesScreenState
    extends State<ClientProjectUpdatesScreen> {
  bool loading = true;
  String? error;
  List<Map<String, dynamic>> projects = [];
  final Map<String, List<Map<String, dynamic>>> stages = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final rows = await appState.api.listMyProjects();
      final loaded = <String, List<Map<String, dynamic>>>{};
      for (final project in rows) {
        final id = project['id']?.toString() ?? '';
        if (id.isNotEmpty) {
          loaded[id] = await appState.api.listProjectStages(id);
        }
      }
      if (!mounted) return;
      setState(() {
        projects = rows;
        stages
          ..clear()
          ..addAll(loaded);
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        loading = false;
        error = e.toString();
      });
    }
  }

  double _progress(List<Map<String, dynamic>> rows) {
    if (rows.isEmpty) return 0;
    final total = rows.fold<double>(
        0, (sum, row) => sum + ((row['progress'] as num?)?.toDouble() ?? 0));
    return (total / rows.length).clamp(0, 100).toDouble();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar:
          const KnrHeader(title: 'Client • Project Updates', showBack: true),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            Text('Progress shared for your projects',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 12),
            if (loading) const LinearProgressIndicator(),
            if (error != null)
              ListTile(
                title: Text(error!),
                trailing:
                    TextButton(onPressed: _load, child: const Text('Retry')),
              ),
            if (!loading && error == null && projects.isEmpty)
              const Text('No project updates are available yet.'),
            for (final project in projects)
              Builder(builder: (context) {
                final id = project['id']?.toString() ?? '';
                final rows = stages[id] ?? const <Map<String, dynamic>>[];
                final progress = _progress(rows);
                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(project['name']?.toString() ?? 'Project',
                            style: Theme.of(context).textTheme.titleMedium),
                        const SizedBox(height: 8),
                        LinearProgressIndicator(value: progress / 100),
                        const SizedBox(height: 5),
                        Text(
                            'Overall stage progress: ${progress.toStringAsFixed(1)}%'),
                        const Divider(),
                        if (rows.isEmpty)
                          const Text('No stage updates recorded.'),
                        for (final stage in rows)
                          ListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            title: Text(stage['name']?.toString() ??
                                'Stage ${stage['stageNumber'] ?? ''}'),
                            subtitle: Text(stage['remarks']?.toString() ?? ''),
                            trailing: Text(
                                '${(stage['progress'] as num?)?.toStringAsFixed(0) ?? '0'}%'),
                          ),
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
