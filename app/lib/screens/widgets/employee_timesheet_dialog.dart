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
      final result = await appState.api.listMyWorklogs(from: _from, to: _to);
      if (!mounted) return;
      setState(() {
        _items = (result['items'] as List?)?.cast<Map<String, dynamic>>() ?? [];
        _totalHours = (result['totalHours'] as num?)?.toDouble() ?? 0;
      });
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Unable to load your timesheet.');
    } finally {
      if (mounted) setState(() => _loading = false);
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
            Card(
              child: ListTile(
                title: const Text('Total recorded hours'),
                trailing: Text(_totalHours.toStringAsFixed(2),
                    style: Theme.of(context).textTheme.titleLarge),
              ),
            ),
            if (_error != null)
              Text(_error!, style: const TextStyle(color: Colors.red)),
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
