import 'package:flutter/material.dart';

import '../../data/app_state.dart';
import '../widgets/common.dart';

class ProjectActivityScreen extends StatefulWidget {
  const ProjectActivityScreen({super.key, required this.project});
  final Map<String, dynamic> project;

  @override
  State<ProjectActivityScreen> createState() => _ProjectActivityScreenState();
}

class _ProjectActivityScreenState extends State<ProjectActivityScreen> {
  bool loading = true;
  String? error;
  List<Map<String, dynamic>> activities = [];

  String get projectId => widget.project['id'].toString();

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
      final rows = await appState.api.listProjectActivity(projectId);
      if (!mounted) return;
      setState(() {
        activities = rows;
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        error = e.toString();
        loading = false;
      });
    }
  }

  IconData _eventIcon(String type) {
    switch (type) {
      case 'PROJECT_CREATED':
        return Icons.add_business_outlined;
      case 'PROJECT_UPDATED':
        return Icons.edit_note_outlined;
      case 'STAGE_UPDATED':
        return Icons.timeline_outlined;
      case 'DOCUMENT_UPLOADED':
        return Icons.upload_file_outlined;
      case 'MESSAGE_SENT':
        return Icons.forum_outlined;
      case 'USER_ASSIGNED':
        return Icons.person_add_alt_1_outlined;
      case 'USER_UNASSIGNED':
        return Icons.person_remove_outlined;
      default:
        return Icons.history_outlined;
    }
  }

  String _dateLabel(dynamic raw) {
    if (raw == null) return 'Date unavailable';
    final parsed = DateTime.tryParse(raw.toString());
    if (parsed == null) return raw.toString();
    final local = parsed.toLocal();
    String two(int value) => value.toString().padLeft(2, '0');
    return '${two(local.day)}-${two(local.month)}-${local.year} '
        '${two(local.hour)}:${two(local.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: KnrHeader(title: 'Project Activity', showBack: true),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            Text(widget.project['name']?.toString() ?? 'Project',
                style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 4),
            Text('Latest 200 recorded project events',
                style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 16),
            if (loading) const LinearProgressIndicator(),
            if (error != null)
              Card(
                child: ListTile(
                  leading: const Icon(Icons.error_outline),
                  title: Text(error!),
                  trailing: TextButton(
                    onPressed: _load,
                    child: const Text('Retry'),
                  ),
                ),
              ),
            if (!loading && error == null && activities.isEmpty)
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(20),
                  child: Text(
                      'No activity has been recorded for this project yet.'),
                ),
              ),
            for (final activity in activities)
              Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  leading: CircleAvatar(
                    child: Icon(
                        _eventIcon(activity['eventType']?.toString() ?? '')),
                  ),
                  title: Text(
                    activity['title']?.toString() ?? 'Project activity',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if ((activity['detail']?.toString() ?? '').isNotEmpty)
                          Text(activity['detail'].toString()),
                        const SizedBox(height: 6),
                        Text(
                          '${activity['actorName'] ?? 'System'}'
                          ' • ${activity['actorRole'] ?? 'system'}',
                          style: Theme.of(context).textTheme.labelSmall,
                        ),
                        Text(
                          _dateLabel(activity['createdAt']),
                          style: Theme.of(context).textTheme.labelSmall,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
