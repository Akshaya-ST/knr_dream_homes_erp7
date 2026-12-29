import 'package:flutter/material.dart';

import '../../data/app_state.dart';
import '../../data/api_client.dart';

class ProjectWorklogReportDialog extends StatefulWidget {
  const ProjectWorklogReportDialog({super.key});

  @override
  State<ProjectWorklogReportDialog> createState() =>
      _ProjectWorklogReportDialogState();
}

class _ProjectWorklogReportDialogState extends State<ProjectWorklogReportDialog> {
  List<Map<String, dynamic>> _projects = [];
  Map<String, dynamic>? _report;
  String? _projectId;
  DateTime _from = DateTime(DateTime.now().year, DateTime.now().month, 1);
  DateTime _to = DateTime.now();
  bool _loadingProjects = true;
  bool _loadingReport = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadProjects();
  }

  Future<void> _loadProjects() async {
    try {
      final projects = await appState.api.listProjects();
      if (!mounted) return;
      setState(() {
        _projects = projects;
        _projectId = projects.isEmpty ? null : projects.first['id']?.toString();
      });
      if (_projectId != null) await _loadReport();
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Unable to load projects.');
    } finally {
      if (mounted) setState(() => _loadingProjects = false);
    }
  }

  String _iso(DateTime value) =>
      '${value.year.toString().padLeft(4, '0')}-'
      '${value.month.toString().padLeft(2, '0')}-'
      '${value.day.toString().padLeft(2, '0')}';

  Future<void> _loadReport() async {
    final id = _projectId;
    if (id == null) return;
    setState(() {
      _loadingReport = true;
      _error = null;
    });
    try {
      final result = await appState.api.getProjectWorklogReport(
        id, from: _from, to: _to);
      if (mounted) setState(() => _report = result);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Unable to load project worklog report.');
    } finally {
      if (mounted) setState(() => _loadingReport = false);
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
    }
  }

  @override
  Widget build(BuildContext context) {
    final byEmployee = (_report?['byEmployee'] as Map?)?.cast<String, dynamic>() ?? {};
    final byTask = (_report?['byTask'] as Map?)?.cast<String, dynamic>() ?? {};
    final total = (_report?['totalHours'] as num?)?.toDouble() ?? 0;
    return AlertDialog(
      title: const Text('Project labour-hour report'),
      content: SizedBox(
        width: 560,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (_loadingProjects)
                const LinearProgressIndicator()
              else if (_projects.isEmpty)
                const Text('No projects are available.')
              else
                DropdownButtonFormField<String>(
                  value: _projectId,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Project',
                    border: OutlineInputBorder(),
                  ),
                  items: _projects.map((project) => DropdownMenuItem<String>(
                    value: project['id']?.toString(),
                    child: Text('${project['name'] ?? project['id']}'),
                  )).toList(),
                  onChanged: (value) => setState(() {
                    _projectId = value;
                    _report = null;
                  }),
                ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _loadingReport ? null : () => _pickDate(start: true),
                      child: Text('From: ${_iso(_from)}'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _loadingReport ? null : () => _pickDate(start: false),
                      child: Text('To: ${_iso(_to)}'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _loadingReport || _projectId == null ? null : _loadReport,
                  icon: const Icon(Icons.analytics_outlined),
                  label: const Text('Generate report'),
                ),
              ),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Text(_error!, style: const TextStyle(color: Colors.red)),
                ),
              if (_loadingReport)
                const Padding(
                  padding: EdgeInsets.all(18),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (_report != null) ...[
                const Divider(height: 28),
                Card(
                  child: ListTile(
                    title: const Text('Total recorded labour hours'),
                    trailing: Text(total.toStringAsFixed(2),
                        style: Theme.of(context).textTheme.titleLarge),
                  ),
                ),
                Text('Hours by employee',
                    style: Theme.of(context).textTheme.titleSmall),
                ...byEmployee.entries.map((entry) => ListTile(
                  dense: true,
                  title: Text(entry.key),
                  trailing: Text((entry.value as num).toStringAsFixed(2)),
                )),
                const Divider(),
                Text('Hours by task',
                    style: Theme.of(context).textTheme.titleSmall),
                ...byTask.entries.map((entry) => ListTile(
                  dense: true,
                  title: Text(entry.key),
                  trailing: Text((entry.value as num).toStringAsFixed(2)),
                )),
              ],
            ],
          ),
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
