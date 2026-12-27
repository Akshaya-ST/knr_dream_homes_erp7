import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../data/app_state.dart';
import '../widgets/common.dart';

class ProjectManagerUpdateDetailsScreen extends StatefulWidget {
  const ProjectManagerUpdateDetailsScreen({super.key});

  @override
  State<ProjectManagerUpdateDetailsScreen> createState() =>
      _ProjectManagerUpdateDetailsScreenState();
}

class _ProjectManagerUpdateDetailsScreenState
    extends State<ProjectManagerUpdateDetailsScreen> {
  final _projectIdCtrl = TextEditingController();
  List<Map<String, dynamic>> _myProjects = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadMyProjects();
  }

  @override
  void dispose() {
    _projectIdCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadMyProjects() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await appState.refreshProjectsRemote();
      final userId = appState.currentUser?.id;
      if (userId == null) {
        throw Exception('Please sign in again to view assigned projects.');
      }
      final assigned = <Map<String, dynamic>>[];
      for (final project in appState.remoteProjects) {
        final id = project['id']?.toString();
        if (id == null || id.isEmpty) continue;
        final links = await appState.api.listProjectAssignments(id);
        if (links.any((item) => item['userId']?.toString() == userId)) {
          assigned.add(project);
        }
      }
      if (!mounted) return;
      setState(() => _myProjects = assigned);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Map<String, dynamic>? _findProject(String id) {
    for (final project in _myProjects) {
      if (project['id']?.toString().toUpperCase() == id.toUpperCase()) {
        return project;
      }
    }
    return null;
  }

  void _openProjectFolder([Map<String, dynamic>? selected]) {
    final entered = (selected?['id'] ?? _projectIdCtrl.text).toString().trim();
    if (entered.isEmpty) {
      setState(() => _error = 'Please enter a Project ID.');
      return;
    }
    final project = _findProject(entered.toUpperCase());
    if (project == null) {
      setState(() => _error = 'That project is not assigned to your account.');
      return;
    }
    setState(() => _error = null);
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _ProjectFolderScreen(project: project),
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
      body: RefreshIndicator(
        onRefresh: _loadMyProjects,
        child: ListView(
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
              'Select one of the projects assigned to your account to view and update its stage progress.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: KnrColors.muted),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: _projectIdCtrl,
              textCapitalization: TextCapitalization.characters,
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.apartment_outlined),
                labelText: 'Project ID',
              ),
              onSubmitted: (_) => _openProjectFolder(),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: _openProjectFolder,
              icon: const Icon(Icons.folder_open),
              label: const Text('OPEN PROJECT FOLDER'),
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(_error!, style: const TextStyle(color: KnrColors.red)),
            ],
            const SizedBox(height: 26),
            const Text(
              'YOUR ASSIGNED PROJECTS',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: KnrColors.primary,
                letterSpacing: 0.8,
              ),
            ),
            const SizedBox(height: 10),
            if (_loading)
              const Padding(
                padding: EdgeInsets.all(28),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_myProjects.isEmpty)
              const Padding(
                padding: EdgeInsets.all(20),
                child: Text(
                  'No projects are assigned to your account yet.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: KnrColors.muted),
                ),
              )
            else
              ..._myProjects.map((project) {
                final id = project['id']?.toString() ?? '';
                final name = project['name']?.toString() ?? 'Project';
                final client =
                    project['client']?.toString() ?? 'Client not set';
                final status = project['status']?.toString() ?? 'PLANNING';
                final location = [
                  project['siteAddress']?.toString(),
                  project['city']?.toString(),
                ].where((v) => v != null && v.isNotEmpty).join(', ');
                return Card(
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: const BorderSide(color: KnrColors.border),
                  ),
                  margin: const EdgeInsets.only(bottom: 10),
                  child: ListTile(
                    leading:
                        const Icon(Icons.apartment, color: KnrColors.primary),
                    title: Text(
                      '$id • $name',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      [client, status, location]
                          .where((v) => v.isNotEmpty)
                          .join(' • '),
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () {
                      _projectIdCtrl.text = id;
                      _openProjectFolder(project);
                    },
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }
}

class _ProjectFolderScreen extends StatefulWidget {
  const _ProjectFolderScreen({required this.project});
  final Map<String, dynamic> project;

  @override
  State<_ProjectFolderScreen> createState() => _ProjectFolderScreenState();
}

class _ProjectFolderScreenState extends State<_ProjectFolderScreen> {
  String get _projectId => widget.project['id'].toString();

  @override
  void initState() {
    super.initState();
    appState.refreshProjectStagesRemote(_projectId);
  }

  Future<void> _editStage(Map<String, dynamic> stage) async {
    final number = int.tryParse(stage['stageNumber']?.toString() ?? '');
    if (number == null) return;
    final progressCtrl = TextEditingController(
      text: (stage['progress'] ?? 0).toString(),
    );
    final remarksCtrl = TextEditingController(
      text: stage['remarks']?.toString() ?? '',
    );
    final formKey = GlobalKey<FormState>();
    String? result;
    var didSave = false;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Update Stage $number'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: progressCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Progress (%)',
                  helperText: 'Enter a value from 0 to 100',
                ),
                validator: (value) {
                  final parsed = int.tryParse(value ?? '');
                  if (parsed == null || parsed < 0 || parsed > 100) {
                    return 'Enter a whole number between 0 and 100.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: remarksCtrl,
                maxLines: 3,
                decoration: const InputDecoration(labelText: 'Site remarks'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('CANCEL'),
          ),
          FilledButton(
            onPressed: () {
              if (!formKey.currentState!.validate()) return;
              didSave = true;
              Navigator.pop(dialogContext);
            },
            child: const Text('SAVE'),
          ),
        ],
      ),
    );
    final progress = int.tryParse(progressCtrl.text);
    if (didSave && progress != null) {
      result = await appState.updateProjectStageRemote(
        projectId: _projectId,
        stageNumber: number,
        progress: progress,
        actualCost: (stage['actualCost'] as num?)?.toInt() ?? 0,
        remarks: remarksCtrl.text,
      );
    }
    progressCtrl.dispose();
    remarksCtrl.dispose();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
          content: Text(result ??
              (didSave ? 'Stage progress saved.' : 'No changes saved.'))),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: KnrHeader(
        title: 'Project Stages • $_projectId',
        showBack: true,
      ),
      body: ListenableBuilder(
        listenable: appState,
        builder: (context, _) {
          final stages = appState.remoteProjectStages[_projectId] ?? const [];
          final loading = appState.projectStagesLoading[_projectId] == true;
          final error = appState.projectStagesErrors[_projectId];
          final name = widget.project['name']?.toString() ?? _projectId;
          return RefreshIndicator(
            onRefresh: () => appState.refreshProjectStagesRemote(_projectId),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(18),
              children: [
                Text(
                  name,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: KnrColors.primaryDark,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Stage progress is loaded from the project database. Saved changes are persisted through the Spring Boot API.',
                  style: const TextStyle(fontSize: 12, color: KnrColors.muted),
                ),
                const SizedBox(height: 18),
                if (loading && stages.isEmpty)
                  const Center(
                    child: Padding(
                      padding: EdgeInsets.all(30),
                      child: CircularProgressIndicator(),
                    ),
                  )
                else if (error != null)
                  Column(
                    children: [
                      Text(error, style: const TextStyle(color: KnrColors.red)),
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        onPressed: () =>
                            appState.refreshProjectStagesRemote(_projectId),
                        icon: const Icon(Icons.refresh),
                        label: const Text('RETRY'),
                      ),
                    ],
                  )
                else if (stages.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(24),
                    child: Text(
                      'No stages are configured for this project yet.',
                      textAlign: TextAlign.center,
                    ),
                  )
                else
                  ...stages.map((stage) {
                    final number = stage['stageNumber']?.toString() ?? '-';
                    final title = stage['name']?.toString() ?? 'Project stage';
                    final progress = (stage['progress'] as num?)?.toInt() ?? 0;
                    final remarks = stage['remarks']?.toString() ?? '';
                    final inspection =
                        stage['inspectionStatus']?.toString() ?? 'pending';
                    final approval =
                        stage['approvalStatus']?.toString() ?? 'pending';
                    return Card(
                      elevation: 0,
                      margin: const EdgeInsets.only(bottom: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: const BorderSide(color: KnrColors.border),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    'Stage $number • $title',
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w700),
                                  ),
                                ),
                                Text('$progress%',
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w800)),
                              ],
                            ),
                            const SizedBox(height: 10),
                            LinearProgressIndicator(
                                value: progress.clamp(0, 100) / 100),
                            const SizedBox(height: 12),
                            Text(
                                'Inspection: $inspection  •  Approval: $approval'),
                            if (remarks.isNotEmpty) ...[
                              const SizedBox(height: 6),
                              Text('Remarks: $remarks'),
                            ],
                            const SizedBox(height: 10),
                            Align(
                              alignment: Alignment.centerRight,
                              child: OutlinedButton.icon(
                                onPressed: () => _editStage(stage),
                                icon: const Icon(Icons.edit_outlined),
                                label: const Text('UPDATE PROGRESS'),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
              ],
            ),
          );
        },
      ),
    );
  }
}
