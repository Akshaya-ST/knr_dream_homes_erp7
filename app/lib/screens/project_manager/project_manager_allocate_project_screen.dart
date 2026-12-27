import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../data/app_state.dart';
import '../widgets/common.dart';

class ProjectManagerAllocateProjectScreen extends StatefulWidget {
  const ProjectManagerAllocateProjectScreen({super.key});

  @override
  State<ProjectManagerAllocateProjectScreen> createState() =>
      _ProjectManagerAllocateProjectScreenState();
}

class _ProjectManagerAllocateProjectScreenState
    extends State<ProjectManagerAllocateProjectScreen> {
  final _userIdCtrl = TextEditingController();
  final _projectIdCtrl = TextEditingController();
  String? _message;
  bool _isError = false;
  bool _saving = false;
  bool _loading = false;
  bool _assignmentsLoading = false;
  List<Map<String, dynamic>> _assignments = [];
  bool _assignmentsRequested = false;

  @override
  void initState() {
    super.initState();
    _loadReferenceData();
  }

  Future<void> _loadReferenceData() async {
    setState(() => _loading = true);
    await Future.wait([
      appState.refreshUsersRemote(),
      appState.refreshProjectsRemote(),
    ]);
    if (!mounted) return;
    setState(() => _loading = false);
  }

  @override
  void dispose() {
    _userIdCtrl.dispose();
    _projectIdCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadAssignments() async {
    final projectId = _projectIdCtrl.text.trim();
    if (projectId.isEmpty) {
      setState(() {
        _isError = true;
        _message = 'Enter a project ID to view its assignments.';
      });
      return;
    }
    setState(() => _assignmentsLoading = true);
    final rows = await appState.loadProjectAssignmentsRemote(projectId);
    if (!mounted) return;
    setState(() {
      _assignments = rows;
      _assignmentsRequested = true;
      _assignmentsLoading = false;
    });
  }

  Future<void> _removeAssignment(String userId) async {
    final projectId = _projectIdCtrl.text.trim();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Remove project access?'),
        content: const Text(
            'This employee or client will no longer be assigned to this project.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Remove')),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _saving = true);
    final error = await appState.removeProjectAssignmentRemote(
      projectId: projectId,
      userId: userId,
    );
    if (!mounted) return;
    setState(() {
      _saving = false;
      _isError = error != null;
      _message = error ?? 'Project assignment removed.';
    });
    if (error == null) await _loadAssignments();
  }

  String _assignmentName(String userId) {
    for (final user in appState.users) {
      if (user.id == userId) return user.fullName;
    }
    return userId;
  }

  Future<void> _assign() async {
    final uid = _userIdCtrl.text.trim();
    final pid = _projectIdCtrl.text.trim();

    if (uid.isEmpty || pid.isEmpty) {
      setState(() {
        _isError = true;
        _message = 'Please enter both Client/Employee ID and Project ID.';
      });
      return;
    }

    setState(() {
      _saving = true;
      _message = null;
    });

    final error = await appState.allocateProjectToUserRemote(
      userIdOrCode: uid,
      projectId: pid,
    );

    if (!mounted) return;
    setState(() {
      _saving = false;
      _isError = error != null;
      _message = error ??
          'Project $pid has been assigned to the selected user and saved.';
    });
    if (error == null) await _loadAssignments();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: const KnrHeader(
        title: 'Project Manager • Allocate Project',
        showBack: true,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text(
            'ALLOCATE PROJECT',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: KnrColors.primaryDark,
            ),
          ),
          const SizedBox(height: 20),
          if (_loading) const LinearProgressIndicator(),
          if (!_loading)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                '${appState.users.length} users and ${appState.remoteProjects.length} projects loaded from the backend.',
                style: const TextStyle(color: KnrColors.muted, fontSize: 12),
              ),
            ),
          TextField(
            controller: _userIdCtrl,
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.badge_outlined),
              labelText: 'Client ID or Employee ID (e.g. CL-001 / EMP-TR01)',
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _projectIdCtrl,
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.apartment_outlined),
              labelText: 'Project ID (e.g. PRJ-001)',
            ),
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: (_saving || _loading) ? null : _assign,
            icon: _saving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.check_circle_outline),
            label: Text(_saving ? 'SAVING...' : 'ASSIGN PROJECT'),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: (_saving || _loading) ? null : _loadReferenceData,
            icon: const Icon(Icons.refresh),
            label: const Text('REFRESH USERS AND PROJECTS'),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: (_saving || _loading || _assignmentsLoading)
                ? null
                : _loadAssignments,
            icon: const Icon(Icons.people_alt_outlined),
            label: const Text('VIEW PROJECT ASSIGNMENTS'),
          ),
          if (_assignmentsLoading) const LinearProgressIndicator(),
          if (!_assignmentsLoading && _assignments.isNotEmpty) ...[
            const SizedBox(height: 16),
            const Text('CURRENT PROJECT ASSIGNMENTS',
                style: TextStyle(
                    fontWeight: FontWeight.w800, color: KnrColors.primaryDark)),
            ..._assignments.map((assignment) {
              final userId = assignment['userId']?.toString() ?? '';
              return Card(
                child: ListTile(
                  leading: const Icon(Icons.person_outline),
                  title: Text(_assignmentName(userId)),
                  subtitle: Text('User ID: $userId'),
                  trailing: IconButton(
                    tooltip: 'Remove assignment',
                    onPressed: _saving ? null : () => _removeAssignment(userId),
                    icon: const Icon(Icons.person_remove_alt_1,
                        color: KnrColors.red),
                  ),
                ),
              );
            }),
          ],
          if (!_assignmentsLoading && appState.projectAssignmentsError != null)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(appState.projectAssignmentsError!,
                  style: const TextStyle(color: KnrColors.red)),
            ),
          if (_assignmentsRequested &&
              !_assignmentsLoading &&
              appState.projectAssignmentsError == null &&
              _assignments.isEmpty)
            const Padding(
              padding: EdgeInsets.only(top: 12),
              child: Text(
                  'No assignments loaded. Enter a valid project ID and select View Project Assignments.'),
            ),
          if (_message != null) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: (_isError ? KnrColors.red : KnrColors.green)
                    .withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: _isError ? KnrColors.red : KnrColors.green,
                ),
              ),
              child: Text(
                _message!,
                style: TextStyle(
                  color: _isError ? KnrColors.red : KnrColors.green,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
