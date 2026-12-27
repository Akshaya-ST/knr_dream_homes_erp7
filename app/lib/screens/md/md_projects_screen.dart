import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../data/app_state.dart';
import '../widgets/common.dart';

class MdProjectsScreen extends StatefulWidget {
  const MdProjectsScreen({super.key});

  @override
  State<MdProjectsScreen> createState() => _MdProjectsScreenState();
}

enum _Filter { all, ongoing, completed }

class _MdProjectsScreenState extends State<MdProjectsScreen> {
  _Filter _filter = _Filter.all;

  @override
  void initState() {
    super.initState();
    appState.refreshProjectsRemote();
  }

  String _status(Map<String, dynamic> p) {
    final status = (p['status'] ?? 'ONGOING').toString().toUpperCase();
    if (status == 'COMPLETED' || status == 'COMPLETE' ||
        status == 'CLOSED' || p['completedOn'] != null) {
      return 'COMPLETED';
    }
    if (status == 'IN_PROGRESS' || status == 'IN PROGRESS') return 'ONGOING';
    return status;
  }

  bool _completed(Map<String, dynamic> p) => _status(p) == 'COMPLETED';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: const KnrHeader(title: 'MD / Owner • All Projects', showBack: true),
      body: AnimatedBuilder(
        animation: appState,
        builder: (context, _) {
          final all = appState.remoteProjects;
          final completed = all.where(_completed).length;
          final ongoing = all.length - completed;
          final visible = all.where((p) {
            if (_filter == _Filter.completed) return _completed(p);
            if (_filter == _Filter.ongoing) return !_completed(p);
            return true;
          }).toList();

          if (appState.projectsLoading && all.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }
          if (appState.projectsError != null && all.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(appState.projectsError!, textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: appState.refreshProjectsRemote,
                      child: const Text('RETRY'),
                    ),
                  ],
                ),
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: appState.refreshProjectsRemote,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              children: [
                Row(
                  children: [
                    _countCard('TOTAL', all.length, Icons.apartment),
                    const SizedBox(width: 8),
                    _countCard('ONGOING', ongoing, Icons.timelapse,
                        color: Colors.orange.shade800),
                    const SizedBox(width: 8),
                    _countCard('COMPLETED', completed, Icons.task_alt,
                        color: KnrColors.green),
                  ],
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  children: [
                    _chip('All', _Filter.all),
                    _chip('Ongoing', _Filter.ongoing),
                    _chip('Completed', _Filter.completed),
                  ],
                ),
                const SizedBox(height: 12),
                if (visible.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 42),
                    child: Center(child: Text('No projects in this category.')),
                  ),
                ...visible.map(_projectTile),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _countCard(String label, int count, IconData icon,
      {Color color = KnrColors.primary}) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
        decoration: BoxDecoration(
          border: Border.all(color: KnrColors.border),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Icon(icon, color: color),
            const SizedBox(height: 5),
            Text('$count', style: TextStyle(
              color: color, fontSize: 20, fontWeight: FontWeight.w900)),
            Text(label, style: const TextStyle(
              fontSize: 9, fontWeight: FontWeight.w800)),
          ],
        ),
      ),
    );
  }

  Widget _chip(String label, _Filter filter) => ChoiceChip(
    label: Text(label),
    selected: _filter == filter,
    onSelected: (_) => setState(() => _filter = filter),
  );

  Widget _projectTile(Map<String, dynamic> p) {
    final status = _status(p);
    final done = status == 'COMPLETED';
    final color = done ? KnrColors.green : Colors.orange.shade800;
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: KnrColors.border),
      ),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: color.withValues(alpha: 0.12),
          child: Icon(Icons.apartment, color: color),
        ),
        title: Text(p['name']?.toString() ?? 'Unnamed project',
            style: const TextStyle(fontWeight: FontWeight.w800)),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            '${p['id'] ?? ''} • Client: ${p['client'] ?? 'Not specified'}\n$status',
          ),
        ),
        isThreeLine: true,
        trailing: const Icon(Icons.chevron_right),
        onTap: () => _showDetails(p),
      ),
    );
  }

  void _showDetails(Map<String, dynamic> p) {
    final status = _status(p);
    final done = status == 'COMPLETED';
    final color = done ? KnrColors.green : Colors.orange.shade800;
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(p['name']?.toString() ?? 'Project details'),
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                _detail('Project ID', p['id']),
                _detail('Status', status, color),
                _detail('Client', p['client']),
                _detail('Manager', p['manager']),
                _detail('Site Engineer', p['siteEngineer']),
                _detail('Project Type', p['projectType']),
                _detail('Site Address', p['siteAddress']),
                _detail('City', p['city']),
                _detail('Start Date', p['startDate']),
                _detail('Target Date', p['targetDate']),
                _detail('Completed On', p['completedOn']),
                _detail('Contract Value', p['contractValue']),
                _detail('Revised Contract Value', p['revisedContractValue']),
                _detail('Client Email', p['clientEmail']),
                _detail('Client Mobile', p['clientMobile']),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx),
              child: const Text('CLOSE')),
        ],
      ),
    );
  }

  Widget _detail(String label, dynamic value, [Color? color]) {
    final text = value?.toString().trim() ?? '';
    if (text.isEmpty || text == '0') return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label.toUpperCase(), style: const TextStyle(
            fontSize: 10, color: KnrColors.muted,
            fontWeight: FontWeight.w800)),
          const SizedBox(height: 2),
          Text(text, style: TextStyle(
            fontWeight: FontWeight.w600, color: color ?? KnrColors.text)),
        ],
      ),
    );
  }
}
