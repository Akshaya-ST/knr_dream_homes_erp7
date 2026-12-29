import 'package:flutter/material.dart';

import '../../data/app_state.dart';
import '../../data/api_client.dart';

class EmployeePerformanceDialog extends StatefulWidget {
  const EmployeePerformanceDialog({super.key, required this.managerView});
  final bool managerView;

  @override
  State<EmployeePerformanceDialog> createState() =>
      _EmployeePerformanceDialogState();
}

class _EmployeePerformanceDialogState extends State<EmployeePerformanceDialog> {
  DateTime _from = DateTime(DateTime.now().year, DateTime.now().month, 1);
  DateTime _to = DateTime.now();
  List<Map<String, dynamic>> _employees = [];
  Map<String, dynamic>? _personal;
  Map<String, dynamic>? _overview;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  String _iso(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      if (widget.managerView) {
        final result = await appState.api.getEmployeePerformance(from: _from, to: _to);
        if (!mounted) return;
        setState(() {
          _employees = (result['employees'] as List?)
                  ?.cast<Map<String, dynamic>>() ??
              [];
          _overview = result;
        });
      } else {
        final result = await appState.api.getMyPerformance(from: _from, to: _to);
        if (!mounted) return;
        setState(() {
          _personal = (result['employee'] as Map?)?.cast<String, dynamic>();
        });
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Unable to load performance data.');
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
    if (selected == null || !mounted) return;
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

  Widget _metric(String label, String value, IconData icon) => SizedBox(
        width: 145,
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon, size: 19),
                const SizedBox(height: 8),
                Text(value, style: Theme.of(context).textTheme.titleLarge),
                Text(label, style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),
        ),
      );

  Widget _employeeCard(Map<String, dynamic> employee) {
    final name = employee['employeeName']?.toString() ?? 'Employee';
    final tasks = (employee['tasks'] as List?)
            ?.cast<Map<String, dynamic>>() ??
        [];
    final updates = (employee['recentProgressUpdates'] as List?)
            ?.cast<Map<String, dynamic>>() ??
        [];
    final progress = (employee['averageProgress'] as num?)?.toDouble() ?? 0;
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ExpansionTile(
        leading: const CircleAvatar(child: Icon(Icons.person_outline)),
        title: Text(name, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(
          '${employee['designation'] ?? employee['role'] ?? 'Staff'}'
          ' • ${employee['department'] ?? 'Department not set'}',
        ),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        children: [
          Wrap(
            spacing: 4,
            runSpacing: 4,
            children: [
              _metric('Completed', '${employee['completedTasks'] ?? 0}', Icons.task_alt),
              _metric('Pending', '${employee['pendingTasks'] ?? 0}', Icons.pending_actions),
              _metric('Overdue', '${employee['overdueTasks'] ?? 0}', Icons.warning_amber_outlined),
              _metric('Review queue', '${employee['awaitingReviewTasks'] ?? 0}', Icons.rate_review_outlined),
              _metric('Logged hours', '${(employee['loggedHours'] as num?)?.toStringAsFixed(2) ?? '0.00'}', Icons.schedule),
              _metric('Avg. progress', '${progress.toStringAsFixed(1)}%', Icons.trending_up),
            ],
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: Text('Assigned tasks', style: Theme.of(context).textTheme.titleSmall),
          ),
          if (tasks.isEmpty)
            const ListTile(title: Text('No tasks assigned.'))
          else
            ...tasks.map((task) => ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              leading: Icon(
                task['done'] == true ? Icons.check_circle : Icons.assignment_outlined,
                color: task['overdue'] == true ? Colors.red : null,
              ),
              title: Text(task['taskTitle']?.toString() ?? 'Task'),
              subtitle: Text(
                'Progress: ${task['progressPercent'] ?? 0}%'
                ' • Due: ${task['dueDate'] ?? 'Not set'}'
                '${task['overdue'] == true ? ' • OVERDUE' : ''}',
              ),
              trailing: Text(task['done'] == true ? 'Done' : (task['approvalStatus'] ?? 'Open').toString()),
            )),
          if (updates.isNotEmpty) ...[
            const Divider(),
            Align(
              alignment: Alignment.centerLeft,
              child: Text('Recent progress updates', style: Theme.of(context).textTheme.titleSmall),
            ),
            ...updates.take(5).map((item) => ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.trending_up),
              title: Text('${item['progressPercent'] ?? 0}% progress • Task #${item['taskId'] ?? ''}'),
              subtitle: Text('${item['note'] ?? ''} • ${item['createdAt'] ?? ''}'),
            )),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final personal = _personal ?? {};
    final title = widget.managerView ? 'Employee performance dashboard' : 'My performance';
    return AlertDialog(
      title: Text(title),
      content: SizedBox(
        width: MediaQuery.of(context).size.width > 820
            ? 760
            : MediaQuery.of(context).size.width * 0.88,
        height: MediaQuery.of(context).size.height > 720
            ? 600
            : MediaQuery.of(context).size.height * 0.72,
        child: Column(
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
                IconButton(
                  tooltip: 'Refresh',
                  onPressed: _loading ? null : _load,
                  icon: const Icon(Icons.refresh),
                ),
              ],
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.all(8),
                child: Text(_error!, style: const TextStyle(color: Colors.red)),
              ),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : widget.managerView
                      ? _employees.isEmpty
                          ? const Center(child: Text('No employee performance records found.'))
                          : ListView(
                              children: [
                                Wrap(
                                  spacing: 4,
                                  runSpacing: 4,
                                  children: [
                                    _metric('Employees', '${_overview?['employeeCount'] ?? 0}', Icons.groups_outlined),
                                    _metric('Completed tasks', '${_overview?['completedTasks'] ?? 0}', Icons.task_alt),
                                    _metric('Pending tasks', '${_overview?['pendingTasks'] ?? 0}', Icons.pending_actions),
                                    _metric('Logged hours', '${(_overview?['totalHours'] as num?)?.toStringAsFixed(2) ?? '0.00'}', Icons.schedule),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                ..._employees.map(_employeeCard),
                              ],
                            )
                      : personal.isEmpty
                          ? const Center(child: Text('No performance data found.'))
                          : ListView(
                              children: [
                                Text(personal['employeeName']?.toString() ?? 'My performance',
                                    style: Theme.of(context).textTheme.titleMedium),
                                const SizedBox(height: 8),
                                _employeeCard(personal),
                              ],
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
