import 'package:flutter/material.dart';

import '../../data/app_state.dart';
import '../../data/api_client.dart';

class TaskWorklogDialog extends StatefulWidget {
  const TaskWorklogDialog({
    super.key,
    required this.task,
    required this.allowCreate,
  });

  final Map<String, dynamic> task;
  final bool allowCreate;

  @override
  State<TaskWorklogDialog> createState() => _TaskWorklogDialogState();
}

class _TaskWorklogDialogState extends State<TaskWorklogDialog> {
  final _hoursController = TextEditingController();
  final _descriptionController = TextEditingController();
  DateTime _workDate = DateTime.now();
  List<Map<String, dynamic>> _items = [];
  bool _loading = true;
  bool _saving = false;
  String? _error;
  double _totalHours = 0;

  int? get _taskId => int.tryParse(widget.task['id']?.toString() ?? '');

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _hoursController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final id = _taskId;
    if (id == null) {
      setState(() {
        _loading = false;
        _error = 'Invalid task ID.';
      });
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await appState.api.listTaskWorklogs(id);
      if (!mounted) return;
      setState(() {
        _items = (result['items'] as List?)?.cast<Map<String, dynamic>>() ?? [];
        _totalHours = (result['totalHours'] as num?)?.toDouble() ?? 0;
      });
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Unable to load task worklogs.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _chooseDate() async {
    final selected = await showDatePicker(
      context: context,
      initialDate: _workDate,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    );
    if (selected != null && mounted) setState(() => _workDate = selected);
  }

  Future<void> _save() async {
    final id = _taskId;
    final hours = double.tryParse(_hoursController.text.trim());
    if (id == null || hours == null || hours <= 0 || hours > 24) {
      setState(() => _error = 'Enter valid hours greater than 0 and up to 24.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await appState.api.createTaskWorklog(
        taskId: id,
        workDate: _workDate,
        hours: hours,
        description: _descriptionController.text.trim(),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Work time recorded successfully.')),
      );
      Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Unable to save this worklog.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  String _dateLabel(dynamic value) {
    final date = DateTime.tryParse(value?.toString() ?? '');
    if (date == null) return 'Date unavailable';
    return '${date.year.toString().padLeft(4, '0')}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.task['title']?.toString() ?? 'Task';
    return AlertDialog(
      title: Text('Worklogs • $title'),
      content: SizedBox(
        width: 560,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (widget.allowCreate) ...[
                Text('Record daily work time',
                    style: Theme.of(context).textTheme.titleSmall),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _saving ? null : _chooseDate,
                        icon: const Icon(Icons.calendar_today_outlined),
                        label: Text(_dateLabel(_workDate.toIso8601String())),
                      ),
                    ),
                    const SizedBox(width: 10),
                    SizedBox(
                      width: 110,
                      child: TextField(
                        controller: _hoursController,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(
                          labelText: 'Hours',
                          hintText: 'e.g. 3.5',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _descriptionController,
                  maxLines: 2,
                  maxLength: 1000,
                  decoration: const InputDecoration(
                    labelText: 'Work summary (optional)',
                    border: OutlineInputBorder(),
                  ),
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: FilledButton.icon(
                    onPressed: _saving ? null : _save,
                    icon: _saving
                        ? const SizedBox(
                            width: 16, height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.save_outlined),
                    label: const Text('Save worklog'),
                  ),
                ),
                const Divider(height: 28),
              ],
              Row(
                children: [
                  Expanded(
                    child: Text('Recorded entries',
                        style: Theme.of(context).textTheme.titleSmall),
                  ),
                  Chip(label: Text('${_totalHours.toStringAsFixed(2)} total hours')),
                  IconButton(
                    tooltip: 'Refresh worklogs',
                    onPressed: _loading ? null : _load,
                    icon: const Icon(Icons.refresh),
                  ),
                ],
              ),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(_error!, style: const TextStyle(color: Colors.red)),
                ),
              if (_loading)
                const Center(child: Padding(
                  padding: EdgeInsets.all(18),
                  child: CircularProgressIndicator(),
                ))
              else if (_items.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 18),
                  child: Text('No work time has been recorded for this task yet.'),
                )
              else
                ..._items.map((item) => ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const CircleAvatar(
                        child: Icon(Icons.schedule_outlined),
                      ),
                      title: Text(
                        '${item['employeeName'] ?? 'Employee'} • '
                        '${(item['hours'] as num?)?.toStringAsFixed(2) ?? '0.00'} hours',
                      ),
                      subtitle: Text(
                        '${_dateLabel(item['workDate'])}'
                        '${(item['description']?.toString() ?? '').isEmpty ? '' : '\n${item['description']}'}',
                      ),
                    )),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Close'),
        ),
      ],
    );
  }
}
