import 'package:flutter/material.dart';

import '../../data/app_state.dart';
import '../../core/theme.dart';

class ProjectGovernanceScreen extends StatefulWidget {
  const ProjectGovernanceScreen({super.key, required this.project});
  final Map<String, dynamic> project;

  @override
  State<ProjectGovernanceScreen> createState() => _ProjectGovernanceScreenState();
}

class _ProjectGovernanceScreenState extends State<ProjectGovernanceScreen> {
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _allocations = [];
  List<Map<String, dynamic>> _risks = [];
  List<Map<String, dynamic>> _users = [];
  List<String> _teamUserIds = [];

  String get _projectId => widget.project['id'].toString();
  String _nameFor(String? id) {
    if (id == null || id.isEmpty) return 'Unassigned';
    final found = _users.where((u) => u['id']?.toString() == id).toList();
    if (found.isEmpty) return id;
    return '${found.first['fullName'] ?? found.first['employeeCode'] ?? id}';
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final values = await Future.wait([
        appState.api.listProjectResourceAllocations(_projectId),
        appState.api.listProjectRisks(_projectId),
        appState.api.listUsers(),
        appState.api.listProjectAssignments(_projectId),
      ]);
      if (!mounted) return;
      setState(() {
        _allocations = values[0] as List<Map<String, dynamic>>;
        _risks = values[1] as List<Map<String, dynamic>>;
        _users = (values[2] as List<Map<String, dynamic>>)
            .where((u) => u['active'] != false &&
                !['client', 'superAdmin'].contains(u['role']?.toString()))
            .toList();
        _teamUserIds = (values[3] as List<Map<String, dynamic>>)
            .map((a) => a['userId']?.toString() ?? '')
            .where((id) => id.isNotEmpty)
            .toList();
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() { _loading = false; _error = e.toString(); });
    }
  }

  void _message(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _deleteAllocation(Map<String, dynamic> row) async {
    final id = int.tryParse(row['id'].toString());
    if (id == null) return;
    final ok = await _confirm('Remove allocation?', 'This removes the selected resource allocation.');
    if (ok != true) return;
    try {
      await appState.api.deleteProjectResourceAllocation(_projectId, id);
      await _load();
      _message('Resource allocation removed.');
    } catch (e) { _message(e.toString()); }
  }

  Future<void> _deleteRisk(Map<String, dynamic> row) async {
    final id = int.tryParse(row['id'].toString());
    if (id == null) return;
    final ok = await _confirm('Delete risk?', 'This permanently removes this risk from the project register.');
    if (ok != true) return;
    try {
      await appState.api.deleteProjectRisk(_projectId, id);
      await _load();
      _message('Project risk deleted.');
    } catch (e) { _message(e.toString()); }
  }

  Future<bool?> _confirm(String title, String message) => showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title), content: Text(message),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
        FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Confirm')),
      ],
    ),
  );

  Future<void> _allocationDialog({Map<String, dynamic>? existing}) async {
    final id = int.tryParse(existing?['id']?.toString() ?? '');
    String? userId = existing?['userId']?.toString();
    final percent = TextEditingController(text: existing?['allocationPercent']?.toString() ?? '100');
    final start = TextEditingController(text: existing?['startDate']?.toString() ?? DateTime.now().toIso8601String().substring(0, 10));
    final end = TextEditingController(text: existing?['endDate']?.toString() ?? DateTime.now().add(const Duration(days: 30)).toIso8601String().substring(0, 10));
    final notes = TextEditingController(text: existing?['notes']?.toString() ?? '');
    String? error;
    var saving = false;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: Text(existing == null ? 'Allocate project resource' : 'Edit resource allocation'),
          content: SizedBox(width: 440, child: SingleChildScrollView(child: Column(
            mainAxisSize: MainAxisSize.min, children: [
              DropdownButtonFormField<String>(
                value: _users.any((u) => u['id']?.toString() == userId) ? userId : null,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Employee / team member'),
                items: _users.where((u) => _teamUserIds.contains(u['id']?.toString())).map((u) => DropdownMenuItem<String>(
                  value: u['id'].toString(),
                  child: Text('${u['fullName'] ?? u['employeeCode'] ?? u['id']} • ${u['employeeCode'] ?? ''}', overflow: TextOverflow.ellipsis),
                )).toList(),
                onChanged: (v) => setDialogState(() => userId = v),
              ),
              TextField(controller: percent, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Allocation percentage (1–100)')),
              TextField(controller: start, decoration: const InputDecoration(labelText: 'Start date (YYYY-MM-DD)')),
              TextField(controller: end, decoration: const InputDecoration(labelText: 'End date (YYYY-MM-DD)')),
              TextField(controller: notes, maxLines: 2, decoration: const InputDecoration(labelText: 'Notes')),
              if (error != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(error!, style: const TextStyle(color: Colors.red))),
            ],
          ))),
          actions: [
            TextButton(onPressed: saving ? null : () => Navigator.pop(dialogContext), child: const Text('Cancel')),
            FilledButton(
              onPressed: saving ? null : () async {
                final p = int.tryParse(percent.text.trim());
                final s = DateTime.tryParse(start.text.trim());
                final e = DateTime.tryParse(end.text.trim());
                if (userId == null || p == null || p < 1 || p > 100 || s == null || e == null || e.isBefore(s)) {
                  setDialogState(() => error = 'Choose an employee, 1–100%, and valid dates.');
                  return;
                }
                setDialogState(() { saving = true; error = null; });
                final payload = {
                  'userId': userId, 'allocationPercent': p,
                  'startDate': start.text.trim(), 'endDate': end.text.trim(), 'notes': notes.text.trim(),
                };
                try {
                  if (existing == null) {
                    await appState.api.createProjectResourceAllocation(_projectId, payload);
                  } else if (id != null) {
                    await appState.api.updateProjectResourceAllocation(_projectId, id, payload);
                  }
                  if (!mounted) return;
                  Navigator.pop(dialogContext);
                  await _load();
                  _message(existing == null ? 'Resource allocation saved.' : 'Resource allocation updated.');
                } catch (e) {
                  setDialogState(() { saving = false; error = e.toString(); });
                }
              },
              child: saving ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : Text(existing == null ? 'Save allocation' : 'Update allocation'),
            ),
          ],
        ),
      ),
    );
    percent.dispose(); start.dispose(); end.dispose(); notes.dispose();
  }

  Future<void> _riskDialog({Map<String, dynamic>? existing}) async {
    final id = int.tryParse(existing?['id']?.toString() ?? '');
    final title = TextEditingController(text: existing?['title']?.toString() ?? '');
    final category = TextEditingController(text: existing?['category']?.toString() ?? 'Schedule');
    final description = TextEditingController(text: existing?['description']?.toString() ?? '');
    final mitigation = TextEditingController(text: existing?['mitigationPlan']?.toString() ?? '');
    final target = TextEditingController(text: existing?['targetDate']?.toString() ?? '');
    int likelihood = int.tryParse(existing?['likelihood']?.toString() ?? '') ?? 3;
    int impact = int.tryParse(existing?['impact']?.toString() ?? '') ?? 3;
    String status = existing?['status']?.toString() ?? 'OPEN';
    String? ownerId = existing?['ownerId']?.toString();
    String? error;
    var saving = false;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: Text(existing == null ? 'Record project risk' : 'Update project risk'),
          content: SizedBox(width: 460, child: SingleChildScrollView(child: Column(
            mainAxisSize: MainAxisSize.min, children: [
              TextField(controller: title, decoration: const InputDecoration(labelText: 'Risk title *')),
              TextField(controller: category, decoration: const InputDecoration(labelText: 'Category *')),
              TextField(controller: description, maxLines: 2, decoration: const InputDecoration(labelText: 'Description')),
              Row(children: [
                Expanded(child: DropdownButtonFormField<int>(
                  value: likelihood, decoration: const InputDecoration(labelText: 'Likelihood'),
                  items: List.generate(5, (i) => DropdownMenuItem(value: i + 1, child: Text('${i + 1}'))),
                  onChanged: (v) => setDialogState(() => likelihood = v ?? 3),
                )),
                const SizedBox(width: 12),
                Expanded(child: DropdownButtonFormField<int>(
                  value: impact, decoration: const InputDecoration(labelText: 'Impact'),
                  items: List.generate(5, (i) => DropdownMenuItem(value: i + 1, child: Text('${i + 1}'))),
                  onChanged: (v) => setDialogState(() => impact = v ?? 3),
                )),
              ]),
              Align(alignment: Alignment.centerLeft, child: Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text('Risk score: ${likelihood * impact}/25', style: const TextStyle(fontWeight: FontWeight.w700)),
              )),
              TextField(controller: mitigation, maxLines: 3, decoration: const InputDecoration(labelText: 'Mitigation plan')),
              TextField(controller: target, decoration: const InputDecoration(labelText: 'Target date (YYYY-MM-DD, optional)')),
              DropdownButtonFormField<String>(
                value: _users.any((u) => u['id']?.toString() == ownerId) ? ownerId : null,
                isExpanded: true, decoration: const InputDecoration(labelText: 'Risk owner (optional)'),
                items: [
                  const DropdownMenuItem<String>(value: '', child: Text('Unassigned')),
                  ..._users.where((u) => _teamUserIds.contains(u['id']?.toString())).map((u) => DropdownMenuItem<String>(value: u['id'].toString(), child: Text(u['fullName']?.toString() ?? u['id'].toString()))),
                ],
                onChanged: (v) => setDialogState(() => ownerId = (v == null || v.isEmpty) ? null : v),
              ),
              DropdownButtonFormField<String>(
                value: status, decoration: const InputDecoration(labelText: 'Status'),
                items: const [
                  DropdownMenuItem(value: 'OPEN', child: Text('Open')),
                  DropdownMenuItem(value: 'MITIGATING', child: Text('Mitigating')),
                  DropdownMenuItem(value: 'RESOLVED', child: Text('Resolved')),
                  DropdownMenuItem(value: 'CLOSED', child: Text('Closed')),
                ],
                onChanged: (v) => setDialogState(() => status = v ?? 'OPEN'),
              ),
              if (error != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(error!, style: const TextStyle(color: Colors.red))),
            ],
          ))),
          actions: [
            TextButton(onPressed: saving ? null : () => Navigator.pop(dialogContext), child: const Text('Cancel')),
            FilledButton(
              onPressed: saving ? null : () async {
                if (title.text.trim().isEmpty || category.text.trim().isEmpty ||
                    (target.text.trim().isNotEmpty && DateTime.tryParse(target.text.trim()) == null)) {
                  setDialogState(() => error = 'Enter a title, category, and a valid optional target date.');
                  return;
                }
                setDialogState(() { saving = true; error = null; });
                final payload = {
                  'title': title.text.trim(), 'category': category.text.trim(),
                  'description': description.text.trim(), 'likelihood': likelihood,
                  'impact': impact, 'mitigationPlan': mitigation.text.trim(),
                  'ownerId': ownerId, 'targetDate': target.text.trim().isEmpty ? null : target.text.trim(),
                  'status': status,
                };
                try {
                  if (existing == null) {
                    await appState.api.createProjectRisk(_projectId, payload);
                  } else if (id != null) {
                    await appState.api.updateProjectRisk(_projectId, id, payload);
                  }
                  if (!mounted) return;
                  Navigator.pop(dialogContext);
                  await _load();
                  _message(existing == null ? 'Project risk recorded.' : 'Project risk updated.');
                } catch (e) {
                  setDialogState(() { saving = false; error = e.toString(); });
                }
              },
              child: saving ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : Text(existing == null ? 'Save risk' : 'Update risk'),
            ),
          ],
        ),
      ),
    );
    title.dispose(); category.dispose(); description.dispose(); mitigation.dispose(); target.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final projectName = widget.project['name']?.toString() ?? _projectId;
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text('Project Governance • $projectName', maxLines: 1, overflow: TextOverflow.ellipsis),
          bottom: const TabBar(tabs: [
            Tab(icon: Icon(Icons.groups_2_outlined), text: 'Resources'),
            Tab(icon: Icon(Icons.warning_amber_outlined), text: 'Risk Register'),
          ]),
          actions: [IconButton(tooltip: 'Refresh', onPressed: _load, icon: const Icon(Icons.refresh))],
        ),
        body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
            ? Center(child: Padding(padding: const EdgeInsets.all(24), child: Column(
                mainAxisSize: MainAxisSize.min, children: [
                  Text(_error!, textAlign: TextAlign.center),
                  const SizedBox(height: 12), FilledButton(onPressed: _load, child: const Text('Retry')),
                ],
              )))
            : TabBarView(children: [
                _buildResources(),
                _buildRisks(),
              ]),
      ),
    );
  }

  Widget _buildResources() => RefreshIndicator(
    onRefresh: _load,
    child: ListView(padding: const EdgeInsets.all(16), children: [
      Row(children: [
        const Expanded(child: Text('RESOURCE ALLOCATION', style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: .5))),
        FilledButton.icon(onPressed: _allocationDialog, icon: const Icon(Icons.add), label: const Text('Allocate')),
      ]),
      const SizedBox(height: 8),
      const Text('Only existing project team members can be selected. Allocation percentages are checked across overlapping project dates, and an employee cannot exceed 100% total allocation.', style: TextStyle(color: Colors.black54, fontSize: 12)),
      const SizedBox(height: 12),
      if (_allocations.isEmpty) const _GovernanceEmpty(text: 'No resources allocated to this project yet.')
      else ..._allocations.map((row) => Card(
        child: ListTile(
          leading: CircleAvatar(child: Text('${row['allocationPercent'] ?? 0}%')),
          title: Text(_nameFor(row['userId']?.toString()), style: const TextStyle(fontWeight: FontWeight.w700)),
          subtitle: Text('${row['startDate']} → ${row['endDate']}\n${row['notes'] ?? 'No notes'}'),
          isThreeLine: true,
          trailing: Wrap(spacing: 0, children: [
            IconButton(tooltip: 'Edit allocation', icon: const Icon(Icons.edit_outlined), onPressed: () => _allocationDialog(existing: row)),
            IconButton(tooltip: 'Remove allocation', icon: const Icon(Icons.delete_outline), onPressed: () => _deleteAllocation(row)),
          ]),
        ),
      )),
    ]),
  );

  Widget _buildRisks() => RefreshIndicator(
    onRefresh: _load,
    child: ListView(padding: const EdgeInsets.all(16), children: [
      Row(children: [
        const Expanded(child: Text('PROJECT RISK REGISTER', style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: .5))),
        FilledButton.icon(onPressed: _riskDialog, icon: const Icon(Icons.add), label: const Text('Add risk')),
      ]),
      const SizedBox(height: 12),
      if (_risks.isEmpty) const _GovernanceEmpty(text: 'No project risks recorded.')
      else ..._risks.map((row) {
        final score = int.tryParse(row['riskScore']?.toString() ?? '') ??
            ((int.tryParse(row['likelihood']?.toString() ?? '') ?? 1) * (int.tryParse(row['impact']?.toString() ?? '') ?? 1));
        final high = score >= 15;
        return Card(
          child: Padding(padding: const EdgeInsets.all(12), child: Column(
            crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(child: Text(row['title']?.toString() ?? 'Untitled risk', style: const TextStyle(fontWeight: FontWeight.w800))),
                Chip(label: Text('$score/25 • ${row['status'] ?? 'OPEN'}')),
                PopupMenuButton<String>(
                  onSelected: (v) {
                    if (v == 'edit') _riskDialog(existing: row);
                    if (v == 'delete') _deleteRisk(row);
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 'edit', child: Text('Edit')),
                    PopupMenuItem(value: 'delete', child: Text('Delete')),
                  ],
                ),
              ]),
              Text('${row['category'] ?? 'General'} • Likelihood ${row['likelihood']} × Impact ${row['impact']}', style: TextStyle(color: high ? Colors.deepOrange : Colors.black54, fontWeight: high ? FontWeight.w700 : FontWeight.normal)),
              if ((row['description'] ?? '').toString().isNotEmpty) Padding(padding: const EdgeInsets.only(top: 6), child: Text(row['description'].toString())),
              if ((row['mitigationPlan'] ?? '').toString().isNotEmpty) Padding(padding: const EdgeInsets.only(top: 6), child: Text('Mitigation: ${row['mitigationPlan']}')),
              const SizedBox(height: 6),
              Text('Owner: ${_nameFor(row['ownerId']?.toString())} • Target: ${row['targetDate'] ?? 'Not set'}', style: const TextStyle(fontSize: 12, color: Colors.black54)),
            ],
          )),
        );
      }),
    ]),
  );
}

class _GovernanceEmpty extends StatelessWidget {
  const _GovernanceEmpty({required this.text});
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 36),
    child: Center(child: Text(text, textAlign: TextAlign.center, style: const TextStyle(color: Colors.black54))),
  );
}
