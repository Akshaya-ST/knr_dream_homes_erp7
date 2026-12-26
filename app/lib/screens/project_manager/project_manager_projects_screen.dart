import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../data/app_state.dart';
import '../../models/models.dart';
import '../widgets/common.dart';

enum _ProjectTab { ongoing, completed, startNew }

class _PmProjectItem {
  _PmProjectItem({
    required this.id,
    required this.name,
    required this.client,
    required this.status,
  });

  final String id;
  final String name;
  final String client;
  final ProjectStatus status;
}

class ProjectManagerProjectsScreen extends StatefulWidget {
  const ProjectManagerProjectsScreen({super.key});

  @override
  State<ProjectManagerProjectsScreen> createState() =>
      _ProjectManagerProjectsScreenState();
}

class _ProjectManagerProjectsScreenState
    extends State<ProjectManagerProjectsScreen> {
  _ProjectTab _selectedTab = _ProjectTab.ongoing;

  /// Demo catalog of projects belonging to this Project Manager.
  List<_PmProjectItem> get _myProjects {
    final pmId = appState.currentUser?.id ?? 'USR-003';
    if (pmId == 'USR-003') {
      return [
        _PmProjectItem(
          id: 'PRJ-001',
          name: 'KNR Residence – Kalapatti',
          client: 'Suresh Kumar',
          status: ProjectStatus.ongoing,
        ),
        _PmProjectItem(
          id: 'PRJ-002',
          name: 'KNR Villa – Singanallur',
          client: 'Priya',
          status: ProjectStatus.ongoing,
        ),
        _PmProjectItem(
          id: 'PRJ-004',
          name: 'KNR Dream Home – Avinashi Rd',
          client: 'Naveen',
          status: ProjectStatus.completed,
        ),
      ];
    }
    return [
      _PmProjectItem(
        id: 'PRJ-001',
        name: 'KNR Residence – Kalapatti',
        client: 'Suresh Kumar',
        status: ProjectStatus.ongoing,
      ),
    ];
  }

  List<_PmProjectItem> get _filteredProjects {
    return _myProjects.where((p) {
      if (_selectedTab == _ProjectTab.ongoing) {
        return p.status == ProjectStatus.ongoing ||
            p.status == ProjectStatus.planning;
      }
      if (_selectedTab == _ProjectTab.completed) {
        return p.status == ProjectStatus.completed;
      }
      return false;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final showStartNew = _selectedTab == _ProjectTab.startNew;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: const KnrHeader(
        title: 'Project Manager • Projects',
        showBack: true,
      ),
      body: Column(
        children: [
          Expanded(
            child: showStartNew
                ? _buildStartNewProjectView()
                : _buildProjectList(),
          ),
          // Bottom navigation bar: ONGOING | COMPLETED | START A NEW PROJECT
          Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(top: BorderSide(color: KnrColors.border)),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            child: Row(
              children: [
                Expanded(
                  child: _BottomTabButton(
                    label: 'ONGOING',
                    selected: _selectedTab == _ProjectTab.ongoing,
                    onTap: () =>
                        setState(() => _selectedTab = _ProjectTab.ongoing),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: _BottomTabButton(
                    label: 'COMPLETED',
                    selected: _selectedTab == _ProjectTab.completed,
                    onTap: () =>
                        setState(() => _selectedTab = _ProjectTab.completed),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  flex: 2,
                  child: _BottomTabButton(
                    label: 'START A NEW PROJECT',
                    selected: _selectedTab == _ProjectTab.startNew,
                    onTap: () =>
                        setState(() => _selectedTab = _ProjectTab.startNew),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProjectList() {
    final list = _filteredProjects;
    if (list.isEmpty) {
      return Center(
        child: Text(
          _selectedTab == _ProjectTab.ongoing
              ? 'No ongoing projects.'
              : 'No completed projects.',
          style: const TextStyle(color: Colors.black54),
        ),
      );
    }

    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      itemCount: list.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (_, i) {
        final p = list[i];
        final color = p.status == ProjectStatus.completed
            ? KnrColors.green
            : KnrColors.primary;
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
              '${p.id} • ${p.name}',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            subtitle: Text('Client: ${p.client} • ${p.status.label}'),
            trailing: Chip(
              label: Text(
                p.status.label,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildStartNewProjectView() {
    final nameCtrl = TextEditingController();
    final clientCtrl = TextEditingController();

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(20),
      children: [
        const Text(
          'START A NEW PROJECT',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: KnrColors.primaryDark,
          ),
        ),
        const SizedBox(height: 20),
        TextField(
          controller: nameCtrl,
          decoration: const InputDecoration(
            prefixIcon: Icon(Icons.apartment_outlined),
            labelText: 'Project Name',
          ),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: clientCtrl,
          decoration: const InputDecoration(
            prefixIcon: Icon(Icons.person_outline),
            labelText: 'Client Name / Client ID',
          ),
        ),
        const SizedBox(height: 20),
        FilledButton.icon(
          onPressed: () {
            if (nameCtrl.text.trim().isEmpty) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Please enter a project name.')),
              );
              return;
            }
            // TODO(backend): POST /projects to create a new project
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  'New project request queued: ${nameCtrl.text.trim()}',
                ),
              ),
            );
            setState(() => _selectedTab = _ProjectTab.ongoing);
          },
          icon: const Icon(Icons.add),
          label: const Text('CREATE PROJECT'),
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
              color: selected ? KnrColors.primary : KnrColors.border,
            ),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: selected ? Colors.white : KnrColors.primaryDark,
            ),
          ),
        ),
      ),
    );
  }
}