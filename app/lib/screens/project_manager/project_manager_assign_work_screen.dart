import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../data/app_state.dart';
import '../../models/models.dart';
import '../widgets/common.dart';

class ProjectManagerAssignWorkScreen extends StatefulWidget {
  const ProjectManagerAssignWorkScreen({super.key});

  @override
  State<ProjectManagerAssignWorkScreen> createState() =>
      _ProjectManagerAssignWorkScreenState();
}

class _ProjectManagerAssignWorkScreenState
    extends State<ProjectManagerAssignWorkScreen> {
  final _empIdCtrl = TextEditingController();
  final _descCtrl = TextEditingController();

  AppUser? _matchedUser;
  String? _idError;

  static const List<String> _basicTasks = [
    'Custom',
    'Site Inspection & Photo Report',
    'Review Material Stock Levels',
    'Prepare Daily Progress Report',
    'Check Slab / Masonry Work',
    'Update BOQ Measurements',
    'Verify Labour Attendance',
    'Client Follow-up & Site Visit',
  ];

  String _selectedTask = 'Custom';
  String? _selectedProjectId;

  @override
  void initState() {
    super.initState();
    appState.refreshUsersRemote().then((_) {
      if (mounted) setState(() {});
    });
    appState.refreshProjectsRemote().then((_) {
      if (!mounted) return;
      setState(() {
        if (_selectedProjectId == null && appState.remoteProjects.isNotEmpty) {
          _selectedProjectId = appState.remoteProjects.first['id']?.toString();
        }
      });
    });
  }

  @override
  void dispose() {
    _empIdCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  void _lookupEmployee(String value) {
    final q = value.trim();
    if (q.isEmpty) {
      setState(() {
        _matchedUser = null;
        _idError = null;
      });
      return;
    }

    final user = appState.findUserByIdOrCode(q);
    setState(() {
      if (user == null) {
        _matchedUser = null;
        _idError = 'No employee or client found for "$q".';
      } else {
        _matchedUser = user;
        _idError = null;
      }
    });
  }

  void _openConfirmDialog() {
    final user = _matchedUser;
    final desc = _descCtrl.text.trim();
    final projectId = _selectedProjectId;

    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a valid Employee / Client ID first.'),
        ),
      );
      return;
    }
    if (projectId == null || projectId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a project first.')),
      );
      return;
    }
    if (desc.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please describe the task before confirming.'),
        ),
      );
      return;
    }

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.arrow_back),
                      tooltip: 'Back',
                      onPressed: () => Navigator.pop(ctx),
                    ),
                    const Expanded(
                      child: Text(
                        'Confirm Task Assignment',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _detailRow('Employee / Client',
                    '${user.fullName} (${user.employeeCode})'),
                _detailRow('Role', user.role.label),
                _detailRow('Email', user.email),
                _detailRow('Project', _projectName(projectId)),
                _detailRow('Task Type', _selectedTask),
                _detailRow('Description', desc),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: const Text('CANCEL'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: KnrColors.green,
                        ),
                        onPressed: () async {
                          final error = await appState.createTaskRemote(
                            title: _selectedTask == 'Custom'
                                ? 'Custom Task'
                                : _selectedTask,
                            description: desc,
                            projectId: projectId,
                            assignedTo: user.id,
                          );
                          if (!mounted) return;
                          if (error != null) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(error)),
                            );
                            return;
                          }
                          Navigator.pop(ctx);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content:
                                  Text('Task assigned to ${user.fullName}.'),
                            ),
                          );
                          setState(() {
                            _empIdCtrl.clear();
                            _descCtrl.clear();
                            _matchedUser = null;
                            _selectedTask = 'Custom';
                          });
                        },
                        child: const Text('CONFIRM'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _projectName(String id) {
    for (final project in appState.remoteProjects) {
      if (project['id']?.toString() == id) {
        return project['name']?.toString() ?? id;
      }
    }
    return id;
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label.toUpperCase(),
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: KnrColors.primary,
              letterSpacing: 0.6,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: Colors.black87,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = _matchedUser;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: const KnrHeader(
        title: 'Project Manager • Assign Work',
        showBack: true,
      ),
      body: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(20),
        children: [
          const Text(
            'ASSIGN WORK',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: KnrColors.primaryDark,
            ),
          ),
          const SizedBox(height: 18),
          TextField(
            controller: _empIdCtrl,
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.badge_outlined),
              labelText: 'Employee / Client ID (e.g. EMP-SE01, CL-001)',
            ),
            onChanged: _lookupEmployee,
          ),
          if (_idError != null) ...[
            const SizedBox(height: 8),
            Text(
              _idError!,
              style: const TextStyle(
                color: KnrColors.red,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          if (user != null) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: KnrColors.background,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: KnrColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        backgroundColor:
                            KnrColors.primary.withValues(alpha: 0.14),
                        child: Text(
                          user.fullName.isNotEmpty ? user.fullName[0] : '?',
                          style: const TextStyle(
                            color: KnrColors.primary,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              user.fullName,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              '${user.role.label} • ${user.employeeCode}',
                              style: const TextStyle(
                                fontSize: 12,
                                color: KnrColors.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text('Email: ${user.email}'),
                  Text('Mobile: ${user.mobile}'),
                  Text('Department: ${user.department}'),
                ],
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'SELECT PROJECT',
              style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: KnrColors.primary,
                  letterSpacing: 0.8),
            ),
            const SizedBox(height: 8),
            if (appState.projectsLoading && appState.remoteProjects.isEmpty)
              const LinearProgressIndicator()
            else if (appState.remoteProjects.isEmpty)
              Text(
                  appState.projectsError ??
                      'No projects are available. Retry loading projects.',
                  style: const TextStyle(color: KnrColors.red))
            else
              DropdownButtonFormField<String>(
                value: appState.remoteProjects.any((project) =>
                        project['id']?.toString() == _selectedProjectId)
                    ? _selectedProjectId
                    : null,
                decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.apartment_outlined),
                    labelText: 'Project'),
                items: appState.remoteProjects.map((project) {
                  final id = project['id']?.toString() ?? '';
                  final name = project['name']?.toString() ?? id;
                  return DropdownMenuItem<String>(
                      value: id,
                      child:
                          Text('$name ($id)', overflow: TextOverflow.ellipsis));
                }).toList(),
                onChanged: (value) =>
                    setState(() => _selectedProjectId = value),
              ),
            const SizedBox(height: 18),
            const Text(
              'SELECT TASK',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: KnrColors.primary,
                letterSpacing: 0.8,
              ),
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              value: _selectedTask,
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.task_alt),
                labelText: 'Task',
              ),
              items: _basicTasks
                  .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                  .toList(),
              onChanged: (v) {
                if (v != null) setState(() => _selectedTask = v);
              },
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _descCtrl,
              maxLines: 4,
              decoration: const InputDecoration(
                alignLabelWithHint: true,
                labelText: 'Describe the task',
                hintText:
                    'Enter detailed instructions, deadline, or site notes...',
              ),
            ),
            const SizedBox(height: 22),
            FilledButton.icon(
              onPressed: _openConfirmDialog,
              icon: const Icon(Icons.send_outlined),
              label: const Text('ASSIGN & NOTIFY'),
            ),
          ],
        ],
      ),
    );
  }
}
