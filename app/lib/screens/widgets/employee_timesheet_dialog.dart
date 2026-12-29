import 'package:flutter/material.dart';

import '../../data/app_state.dart';
import '../../data/api_client.dart';

class EmployeeTimesheetDialog extends StatefulWidget {
  const EmployeeTimesheetDialog({super.key});

  @override
  State<EmployeeTimesheetDialog> createState() =>
      _EmployeeTimesheetDialogState();
}

class _EmployeeTimesheetDialogState extends State<EmployeeTimesheetDialog> {
  DateTime _from = DateTime(DateTime.now().year, DateTime.now().month, 1);
  DateTime _to = DateTime.now();
  List<Map<String, dynamic>> _items = [];
  List<Map<String, dynamic>> _projects = [];
  List<Map<String, dynamic>> _submissions = [];
  String? _selectedProjectId;
  bool _submitting = false;
  double _totalHours = 0;
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  String _iso(DateTime value) =>
      '${value.year.toString().padLeft(4, '0')}-'
      '${value.month.toString().padLeft(2, '0')}-'
      '${value.day.toString().padLeft(2, '0')}';

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait([
        appState.api.listMyWorklogs(from: _from, to: _to),
        appState.api.listMyProjects(),
        appState.api.listMyTimesheets(),
      ]);
      final result = results[0] as Map<String, dynamic>;
      if (!mounted) return;
      setState(() {
        _items = (result['items'] as List?)?.cast<Map<String, dynamic>>() ?? [];
        _totalHours = (result['totalHours'] as num?)?.toDouble() ?? 0;
        _projects = (results[1] as List).cast<Map<String, dynamic>>();
        _submissions = (results[2] as List).cast<Map<String, dynamic>>();
        if (_selectedProjectId == null && _projects.isNotEmpty) _selectedProjectId = _projects.first['id']?.toString();
      });
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Unable to load your timesheet.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }


  Future<void> _submit() async {
    final projectId = _selectedProjectId;
    if (projectId == null || projectId.isEmpty) return;
    setState(() => _submitting = true);
    try {
      await appState.api.submitTimesheet(projectId: projectId, from: _from, to: _to);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Timesheet submitted for manager approval.')),
      );
      await _load();
    } on ApiException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _pickDate({required bool start}) async {
    final selected = await showDatePicker(
      context: context,
      initialDate: start ? _from : _to,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    );
    if (selected != null && mounted) {
      setState(() {
        if (start) {
          _from = selected;
          if (_from.isAfter(_to)) _to = _from;
        } else {
          _to = selected;
          if (_to.isBefore(_from)) _from = _to;
        }
      });
      await _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('My employee timesheet'),
      content: SizedBox(
        width: 560,
        height: 500,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _loading ? null : () => _pickDate(start: true),
                    child: Text('From: ${_iso(_from)}'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton(
                    onPressed: _loading ? null : () => _pickDate(start: false),
                    child: Text('To: ${_iso(_to)}'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (_projects.isNotEmpty) ...[
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                value: _selectedProjectId,
                decoration: const InputDecoration(labelText: 'Project for submission'),
                items: _projects.map((project) => DropdownMenuItem<String>(
                  value: project['id']?.toString(),
                  child: Text('${project['name'] ?? project['id']}'),
                )).toList(),
                onChanged: _loading || _submitting ? null : (value) => setState(() => _selectedProjectId = value),
              ),
              Align(alignment: Alignment.centerRight, child: FilledButton.icon(
                onPressed: _loading || _submitting || _items.where((e) => e['projectId']?.toString() == _selectedProjectId).isEmpty ? null : _submit,
                icon: _submitting ? const SizedBox(width: 16,height: 16,child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.send_outlined),
                label: Text(_submitting ? 'Submitting...' : 'Submit selected project period'),
              )),
            ],
            Card(
              child: ListTile(
                title: const Text('Total recorded hours'),
                trailing: Text(_totalHours.toStringAsFixed(2),
                    style: Theme.of(context).textTheme.titleLarge),
              ),
            ),
            if (_error != null)
              Text(_error!, style: const TextStyle(color: Colors.red)),
            if (_submissions.isNotEmpty) ...[
              const Align(alignment: Alignment.centerLeft, child: Text('Submission history', style: TextStyle(fontWeight: FontWeight.w700))),
              SizedBox(height: 92, child: ListView.builder(
                itemCount: _submissions.length,
                itemBuilder: (_, index) {
                  final item = _submissions[index];
                  return ListTile(dense: true, title: Text('${item['projectId']} • ${item['periodStart']} to ${item['periodEnd']}'),
                    subtitle: Text('${item['totalHours'] ?? 0} hours • ${item['entryCount'] ?? 0} entries${(item['remarks'] ?? '').toString().isEmpty ? '' : ' • ${item['remarks']}'}'),
                    trailing: Text(item['status']?.toString() ?? 'SUBMITTED'));
                },
              )),
            ],
            if (_loading)
              const Padding(
                padding: EdgeInsets.all(20),
                child: CircularProgressIndicator(),
              )
            else if (_items.isEmpty)
              const Padding(
                padding: EdgeInsets.all(18),
                child: Text('No worklogs found for this date range.'),
              )
            else
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: _items.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final item = _items[index];
                    return ListTile(
                      dense: true,
                      leading: const Icon(Icons.schedule_outlined),
                      title: Text(item['taskTitle']?.toString() ?? 'Task'),
                      subtitle: Text(
                        '${item['projectId'] ?? ''} • ${item['workDate'] ?? ''}'
                        '${(item['description']?.toString() ?? '').isEmpty ? '' : '\n${item['description']}'}',
                      ),
                      trailing: Text(
                        '${(item['hours'] as num?)?.toStringAsFixed(2) ?? '0.00'} h',
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Close'),
        ),
      ],
    );
  }
}
