import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../widgets/common.dart';

class _PmProjectRecord {
  _PmProjectRecord({
    required this.id,
    required this.name,
    required this.client,
    required this.status,
    required this.location,
  });

  final String id;
  final String name;
  final String client;
  final String status;
  final String location;
}

class ProjectManagerUpdateDetailsScreen extends StatefulWidget {
  const ProjectManagerUpdateDetailsScreen({super.key});

  @override
  State<ProjectManagerUpdateDetailsScreen> createState() =>
      _ProjectManagerUpdateDetailsScreenState();
}

class _ProjectManagerUpdateDetailsScreenState
    extends State<ProjectManagerUpdateDetailsScreen> {
  final _projectIdCtrl = TextEditingController();
  String? _error;

  /// Ongoing + Completed projects belonging to this Project Manager.
  final List<_PmProjectRecord> _myProjects = [
    _PmProjectRecord(
      id: 'PRJ-001',
      name: 'KNR Residence – Kalapatti',
      client: 'Suresh Kumar',
      status: 'ONGOING',
      location: 'Kalapatti, Coimbatore',
    ),
    _PmProjectRecord(
      id: 'PRJ-002',
      name: 'KNR Villa – Singanallur',
      client: 'Priya',
      status: 'ONGOING',
      location: 'Singanallur, Coimbatore',
    ),
    _PmProjectRecord(
      id: 'PRJ-004',
      name: 'KNR Dream Home – Avinashi Rd',
      client: 'Naveen',
      status: 'COMPLETED',
      location: 'Avinashi Rd, Coimbatore',
    ),
  ];

  @override
  void dispose() {
    _projectIdCtrl.dispose();
    super.dispose();
  }

  void _openProjectFolder() {
    final entered = _projectIdCtrl.text.trim().toUpperCase();
    if (entered.isEmpty) {
      setState(() => _error = 'Please enter a Project ID (e.g. PRJ-001).');
      return;
    }

    _PmProjectRecord? match;
    for (final p in _myProjects) {
      if (p.id.toUpperCase() == entered) {
        match = p;
        break;
      }
    }

    if (match == null) {
      setState(() {
        _error =
            'Project ID "$entered" is not in your ongoing or completed projects list.';
      });
      return;
    }

    setState(() => _error = null);
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _ProjectFolderScreen(project: match!),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: const KnrHeader(
        title: 'Project Manager • Update Details',
        showBack: true,
      ),
      body: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(20),
        children: [
          const Text(
            'OPEN PROJECT FOLDER',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: KnrColors.primaryDark,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Enter the Project ID assigned to you to update project details.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: KnrColors.muted),
          ),
          const SizedBox(height: 24),
          TextField(
            controller: _projectIdCtrl,
            textCapitalization: TextCapitalization.characters,
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.apartment_outlined),
              labelText: 'Project ID (e.g. PRJ-001)',
            ),
            onSubmitted: (_) => _openProjectFolder(),
          ),
          if (_error != null) ...[
            const SizedBox(height: 10),
            Text(
              _error!,
              style: const TextStyle(
                color: KnrColors.red,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          const SizedBox(height: 18),
          FilledButton.icon(
            onPressed: _openProjectFolder,
            icon: const Icon(Icons.folder_open),
            label: const Text('OPEN PROJECT FOLDER'),
          ),
          const SizedBox(height: 28),
          const Text(
            'YOUR PROJECTS (ONGOING / COMPLETED)',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: KnrColors.primary,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: 10),
          ..._myProjects.map(
            (p) => Card(
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: const BorderSide(color: KnrColors.border),
              ),
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                leading: Icon(
                  Icons.apartment,
                  color: p.status == 'COMPLETED'
                      ? KnrColors.green
                      : KnrColors.primary,
                ),
                title: Text(
                  '${p.id} • ${p.name}',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text('${p.client} • ${p.status} • ${p.location}'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  _projectIdCtrl.text = p.id;
                  _openProjectFolder();
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProjectFolderScreen extends StatelessWidget {
  const _ProjectFolderScreen({required this.project});
  final _PmProjectRecord project;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: KnrHeader(
        title: 'Project Folder • ${project.id}',
        showBack: true,
      ),
      body: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            project.name,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: KnrColors.primaryDark,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '${project.client} • ${project.location}',
            style: const TextStyle(fontSize: 13, color: KnrColors.muted),
          ),
          const SizedBox(height: 12),
          Chip(
            label: Text(
              project.status,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: project.status == 'COMPLETED'
                    ? KnrColors.green
                    : KnrColors.primary,
              ),
            ),
          ),
          const SizedBox(height: 24),
          const Center(
            child: Text(
              'PROJECT FOLDER',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: Colors.black54,
                letterSpacing: 1.1,
              ),
            ),
          ),
        ],
      ),
    );
  }
}