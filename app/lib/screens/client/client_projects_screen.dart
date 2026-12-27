import 'package:flutter/material.dart';

import '../../data/app_state.dart';
import '../widgets/common.dart';
import 'client_project_detail_screen.dart';

class ClientProjectsScreen extends StatefulWidget {
  const ClientProjectsScreen({super.key});

  @override
  State<ClientProjectsScreen> createState() => _ClientProjectsScreenState();
}

class _ClientProjectsScreenState extends State<ClientProjectsScreen> {
  bool loading = true;
  String? error;
  List<Map<String, dynamic>> projects = [];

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
      if (!mounted) return;
      setState(() {
        projects = rows;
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const KnrHeader(title: 'Client • My Projects', showBack: true),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            Text('Projects assigned to your client account',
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
              const Padding(
                padding: EdgeInsets.all(24),
                child:
                    Text('No projects are currently linked to your account.'),
              ),
            for (final project in projects)
              Card(
                child: ListTile(
                  leading:
                      const CircleAvatar(child: Icon(Icons.home_work_outlined)),
                  title: Text(project['name']?.toString() ?? 'Project'),
                  subtitle: Text([
                    project['id']?.toString() ?? '',
                    project['status']?.toString() ?? 'Status unavailable',
                    if (project['targetDate'] != null)
                      'Target: ${project['targetDate']}',
                  ].where((v) => v.isNotEmpty).join(' • ')),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    final id = project['id']?.toString() ?? '';
                    if (id.isEmpty) return;
                    Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ClientProjectDetailScreen(
                            project: project,
                          ),
                        ));
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}
