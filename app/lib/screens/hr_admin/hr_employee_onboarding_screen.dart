import 'package:flutter/material.dart';

import '../../data/app_state.dart';
import '../../models/models.dart';

class HrEmployeeOnboardingScreen extends StatefulWidget {
  const HrEmployeeOnboardingScreen({super.key});
  @override
  State<HrEmployeeOnboardingScreen> createState() => _HrEmployeeOnboardingScreenState();
}

class _HrEmployeeOnboardingScreenState extends State<HrEmployeeOnboardingScreen> {
  final _notes = TextEditingController();
  final Map<String, bool> _checks = {
    'identityVerified': false, 'addressVerified': false,
    'educationVerified': false, 'bankDetailsCollected': false,
    'policyAcknowledged': false, 'orientationCompleted': false,
    'equipmentIssued': false,
  };
  List<Map<String, dynamic>> _records = [];
  String? _selectedUserId;
  String _employmentType = 'FULL_TIME';
  DateTime _startDate = DateTime.now();
  bool _loading = true, _saving = false;
  String? _error;

  @override
  void initState() { super.initState(); _load(); }
  @override
  void dispose() { _notes.dispose(); super.dispose(); }

  List<AppUser> get _employees => appState.users
      .where((u) => u.role != UserRole.client).toList()
    ..sort((a, b) => a.fullName.compareTo(b.fullName));

  Map<String, dynamic>? get _currentRecord {
    for (final row in _records) {
      if (row['userId']?.toString() == _selectedUserId) return row;
    }
    return null;
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      await appState.refreshUsersRemote();
      if (appState.usersError != null) throw Exception(appState.usersError);
      final rows = await appState.api.listEmployeeOnboarding();
      if (!mounted) return;
      setState(() {
        _records = rows;
        _selectedUserId ??= _employees.isEmpty ? null : _employees.first.id;
        _applyRecord();
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() { _error = e.toString(); _loading = false; });
    }
  }

  void _applyRecord() {
    final row = _currentRecord;
    for (final key in _checks.keys) { _checks[key] = row?[key] == true; }
    _employmentType = row?['employmentType']?.toString() ?? 'FULL_TIME';
    _startDate = DateTime.tryParse(row?['startDate']?.toString() ?? '') ?? DateTime.now();
    _notes.text = row?['notes']?.toString() ?? '';
  }

  Future<void> _chooseDate() async {
    final value = await showDatePicker(
      context: context, initialDate: _startDate,
      firstDate: DateTime(1990), lastDate: DateTime.now().add(const Duration(days: 730)),
    );
    if (value != null && mounted) setState(() => _startDate = value);
  }

  Future<void> _save() async {
    final userId = _selectedUserId;
    if (userId == null) return;
    setState(() { _saving = true; _error = null; });
    try {
      final data = <String, dynamic>{
        'startDate': _startDate.toIso8601String().split('T').first,
        'employmentType': _employmentType, ..._checks, 'notes': _notes.text.trim(),
      };
      final saved = await appState.api.saveEmployeeOnboarding(userId, data);
      if (!mounted) return;
      setState(() {
        _records.removeWhere((row) => row['userId']?.toString() == userId);
        _records.insert(0, saved);
        _saving = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(saved['status'] == 'COMPLETED'
            ? 'Employee onboarding completed.' : 'Onboarding progress saved.'),
      ));
    } catch (e) {
      if (!mounted) return;
      setState(() { _saving = false; _error = e.toString(); });
    }
  }

  Widget _check(String key, String label) => CheckboxListTile(
    contentPadding: EdgeInsets.zero, value: _checks[key] ?? false, title: Text(label),
    controlAffinity: ListTileControlAffinity.leading,
    onChanged: _saving ? null : (value) => setState(() => _checks[key] = value ?? false),
  );

  @override
  Widget build(BuildContext context) {
    final employee = _employees.where((u) => u.id == _selectedUserId);
    final employeeName = employee.isEmpty ? 'Select employee' : employee.first.fullName;
    final completed = _checks.values.where((v) => v).length;
    return Scaffold(
      appBar: AppBar(title: const Text('Employee Onboarding'), actions: [
        IconButton(tooltip: 'Refresh onboarding', onPressed: _loading || _saving ? null : _load,
          icon: const Icon(Icons.refresh)),
      ]),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _employees.isEmpty
              ? const Center(child: Text('No employee accounts are available.'))
              : ListView(padding: const EdgeInsets.all(16), children: [
                  if (_error != null)
                    Card(child: ListTile(title: Text(_error!),
                      trailing: IconButton(tooltip: 'Retry', onPressed: _load,
                        icon: const Icon(Icons.refresh)))),
                  DropdownButtonFormField<String>(
                    value: _selectedUserId, isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Employee', border: OutlineInputBorder()),
                    items: _employees.map((u) => DropdownMenuItem(
                      value: u.id, child: Text('${u.fullName} • ${u.employeeCode}'))).toList(),
                    onChanged: _saving ? null : (value) => setState(() {
                      _selectedUserId = value; _applyRecord(); _error = null;
                    }),
                  ),
                  const SizedBox(height: 12),
                  Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(employeeName, style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: 6),
                      Text('Checklist progress: $completed of 7'),
                      const SizedBox(height: 8),
                      LinearProgressIndicator(value: completed / 7),
                      const SizedBox(height: 8),
                      Text('Status: ${_currentRecord?['status'] ?? 'NOT STARTED'}'),
                    ],
                  ))),
                  const SizedBox(height: 12),
                  Text('Employment details', style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    value: _employmentType,
                    decoration: const InputDecoration(labelText: 'Employment type', border: OutlineInputBorder()),
                    items: const [
                      DropdownMenuItem(value: 'FULL_TIME', child: Text('Full-time')),
                      DropdownMenuItem(value: 'PART_TIME', child: Text('Part-time')),
                      DropdownMenuItem(value: 'CONTRACT', child: Text('Contract')),
                      DropdownMenuItem(value: 'INTERN', child: Text('Intern')),
                    ],
                    onChanged: _saving ? null : (value) => setState(() => _employmentType = value ?? 'FULL_TIME'),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(onPressed: _saving ? null : _chooseDate,
                    icon: const Icon(Icons.calendar_month),
                    label: Text('Employment start date: ${_startDate.toIso8601String().split('T').first}')),
                  const SizedBox(height: 16),
                  Text('Onboarding checklist', style: Theme.of(context).textTheme.titleMedium),
                  _check('identityVerified', 'Identity document verified'),
                  _check('addressVerified', 'Address document verified'),
                  _check('educationVerified', 'Education documents verified'),
                  _check('bankDetailsCollected', 'Bank details collected'),
                  _check('policyAcknowledged', 'Company policies acknowledged'),
                  _check('orientationCompleted', 'Employee orientation completed'),
                  _check('equipmentIssued', 'Required equipment issued'),
                  const SizedBox(height: 8),
                  TextField(controller: _notes, minLines: 2, maxLines: 4,
                    decoration: const InputDecoration(labelText: 'HR onboarding notes', border: OutlineInputBorder())),
                  const SizedBox(height: 16),
                  FilledButton.icon(onPressed: _saving ? null : _save,
                    icon: _saving ? const SizedBox(width: 18, height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.save_outlined),
                    label: Text(_saving ? 'SAVING...' : 'SAVE ONBOARDING')),
                ]),
    );
  }
}
