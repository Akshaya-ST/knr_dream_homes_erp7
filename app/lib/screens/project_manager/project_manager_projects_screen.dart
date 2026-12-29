import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../data/app_state.dart';
import '../widgets/common.dart';
import '../client/client_project_detail_screen.dart';
import 'project_timeline_screen.dart';
import '../finance_officer/finance_officer_project_finance_screen.dart';
import 'project_governance_screen.dart';
import 'project_reports_screen.dart';

enum _ProjectTab { ongoing, completed, startNew }

class ProjectManagerProjectsScreen extends StatefulWidget {
  const ProjectManagerProjectsScreen({super.key});

  @override
  State<ProjectManagerProjectsScreen> createState() =>
      _ProjectManagerProjectsScreenState();
}

class _ProjectManagerProjectsScreenState
    extends State<ProjectManagerProjectsScreen> {
  _ProjectTab _selectedTab = _ProjectTab.ongoing;
  final _nameCtrl = TextEditingController();
  final _clientCtrl = TextEditingController();
  bool _creating = false;

  @override
  void initState() {
    super.initState();
    appState.refreshProjectsRemote();
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _clientCtrl.dispose();
    super.dispose();
  }

  String _status(Map<String, dynamic> project) =>
      (project['status'] ?? 'PLANNING').toString().toUpperCase();

  bool _isCompleted(Map<String, dynamic> project) =>
      _status(project) == 'COMPLETED';

  List<Map<String, dynamic>> get _filteredProjects => appState.remoteProjects
      .where((p) => _selectedTab == _ProjectTab.completed
          ? _isCompleted(p)
          : !_isCompleted(p))
      .toList();

  Future<void> _createProject() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a project name.')),
      );
      return;
    }
    setState(() => _creating = true);
    final error = await appState.createProjectRemote(
      name: name,
      client: _clientCtrl.text.trim(),
    );
    if (!mounted) return;
    setState(() => _creating = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(error ?? 'Project created successfully.')),
    );
    if (error == null) {
      _nameCtrl.clear();
      _clientCtrl.clear();
      setState(() => _selectedTab = _ProjectTab.ongoing);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar:
          const KnrHeader(title: 'Project Manager • Projects', showBack: true),
      body: Column(children: [
        Expanded(
          child: _selectedTab == _ProjectTab.startNew
              ? _buildStartNewProjectView()
              : _buildProjectList(),
        ),
        Container(
          decoration: BoxDecoration(
            color: Theme.of(context).cardColor,
            border: Border(
              top: BorderSide(color: Theme.of(context).dividerColor),
            ),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          child: Row(children: [
            Expanded(
                child: _BottomTabButton(
              label: 'ONGOING',
              selected: _selectedTab == _ProjectTab.ongoing,
              onTap: () => setState(() => _selectedTab = _ProjectTab.ongoing),
            )),
            const SizedBox(width: 6),
            Expanded(
                child: _BottomTabButton(
              label: 'COMPLETED',
              selected: _selectedTab == _ProjectTab.completed,
              onTap: () => setState(() => _selectedTab = _ProjectTab.completed),
            )),
            const SizedBox(width: 6),
            Expanded(
                flex: 2,
                child: _BottomTabButton(
                  label: 'START A NEW PROJECT',
                  selected: _selectedTab == _ProjectTab.startNew,
                  onTap: () =>
                      setState(() => _selectedTab = _ProjectTab.startNew),
                )),
          ]),
        ),
      ]),
    );
  }

  Widget _buildProjectList() {
    return AnimatedBuilder(
      animation: appState,
      builder: (context, _) {
        if (appState.projectsLoading && appState.remoteProjects.isEmpty) {
          return const Center(child: CircularProgressIndicator());
        }
        if (appState.projectsError != null && appState.remoteProjects.isEmpty) {
          return Center(
              child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text(appState.projectsError!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              FilledButton(
                  onPressed: appState.refreshProjectsRemote,
                  child: const Text('Retry')),
            ]),
          ));
        }
        final list = _filteredProjects;
        if (list.isEmpty) {
          return Center(
              child: Text(_selectedTab == _ProjectTab.ongoing
                  ? 'No ongoing projects found in the database.'
                  : 'No completed projects found in the database.'));
        }
        return RefreshIndicator(
          onRefresh: appState.refreshProjectsRemote,
          child: ListView.separated(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            itemCount: list.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (_, i) {
              final p = list[i];
              final status = _status(p);
              final completed = _isCompleted(p);
              final color = completed ? KnrColors.green : KnrColors.primary;
              return Card(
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
                  title: Text(
                      '${p['id'] ?? ''} • ${p['name'] ?? 'Unnamed project'}',
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text(
                      'Client: ${p['client'] ?? 'Not specified'} • $status'),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ClientProjectDetailScreen(project: p),
                    ),
                  ),
                  trailing: Wrap(
                    spacing: 0,
                    children: [
                      IconButton(
                        tooltip: 'Project milestones and Gantt timeline',
                        icon: const Icon(Icons.view_timeline_outlined),
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => ProjectTimelineScreen(project: p),
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Project budget and cost forecast',
                        icon: const Icon(Icons.account_balance_wallet_outlined),
                        onPressed: () => Navigator.push(context, MaterialPageRoute(
                          builder: (_) => FinanceOfficerProjectFinanceScreen(
                            initialProjectId: p['id']?.toString(), readOnly: true,
                          ),
                        )),
                      ),
                      IconButton(
                        tooltip: 'Resource allocation and project risks',
                        icon: const Icon(Icons.groups_2_outlined),
                        onPressed: () => Navigator.push(context, MaterialPageRoute(
                          builder: (_) => ProjectGovernanceScreen(project: p),
                        )),
                      ),
                      IconButton(
                        tooltip: 'Project reports and timesheet approvals',
                        icon: const Icon(Icons.assessment_outlined),
                        onPressed: () => Navigator.push(context, MaterialPageRoute(
                          builder: (_) => ProjectReportsScreen(project: p),
                        )),
                      ),
                      IconButton(
                        tooltip: 'Refresh projects',
                        icon: const Icon(Icons.refresh),
                        onPressed: appState.refreshProjectsRemote,
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildStartNewProjectView() {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(20),
      children: [
        const Text('START A NEW PROJECT',
            textAlign: TextAlign.center,
            style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: KnrColors.primaryDark)),
        const SizedBox(height: 20),
        TextField(
            controller: _nameCtrl,
            decoration: const InputDecoration(
                prefixIcon: Icon(Icons.apartment_outlined),
                labelText: 'Project Name')),
        const SizedBox(height: 14),
        TextField(
            controller: _clientCtrl,
            decoration: const InputDecoration(
                prefixIcon: Icon(Icons.person_outline),
                labelText: 'Client Name / Client ID')),
        const SizedBox(height: 20),
        FilledButton.icon(
          onPressed: _creating ? null : _createProject,
          icon: _creating
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2))
              : const Icon(Icons.add),
          label: Text(_creating ? 'CREATING...' : 'CREATE PROJECT'),
        ),
      ],
    );
  }
}

class _BottomTabButton extends StatelessWidget {
  const _BottomTabButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? KnrColors.primary : Colors.white,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Container(
          height: 44,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
                color: selected ? KnrColors.primary : KnrColors.border),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: Text(label,
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: selected ? Colors.white : KnrColors.primaryDark)),
        ),
      ),
    );
  }
}
