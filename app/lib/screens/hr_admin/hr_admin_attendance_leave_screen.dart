import 'package:flutter/material.dart';

import '../../data/app_state.dart';
import '../../models/models.dart';

class HrAdminAttendanceLeaveScreen extends StatefulWidget {
  const HrAdminAttendanceLeaveScreen({super.key});

  @override
  State<HrAdminAttendanceLeaveScreen> createState() =>
      _HrAdminAttendanceLeaveScreenState();
}

class _HrAdminAttendanceLeaveScreenState
    extends State<HrAdminAttendanceLeaveScreen>
    with SingleTickerProviderStateMixin {
  late final TabController tabs;
  DateTime selectedDate = DateTime.now();
  bool attendanceLoading = false;
  bool leaveLoading = false;
  String? attendanceError;
  String? leaveError;
  List<Map<String, dynamic>> attendanceRows = [];
  List<Map<String, dynamic>> leaveRows = [];
  final Map<String, String> selectedStatuses = {};
  final Set<String> savingUsers = {};
  final Set<String> reviewingLeaves = {};

  @override
  void initState() {
    super.initState();
    tabs = TabController(length: 2, vsync: this);
    _loadAttendance();
    _loadLeaves();
    _loadEmployees();
  }

  Future<void> _loadEmployees() async {
    await appState.refreshUsersRemote();
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    tabs.dispose();
    super.dispose();
  }

  String _date(DateTime value) =>
      '${value.year}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}';

  Future<void> _loadAttendance() async {
    setState(() { attendanceLoading = true; attendanceError = null; });
    try {
      final rows = await appState.api.listHrAttendance(selectedDate);
      if (!mounted) return;
      setState(() {
        attendanceRows = rows;
        selectedStatuses
          ..clear()
          ..addEntries(rows.map((r) => MapEntry(
            r['userId']?.toString() ?? '',
            r['status']?.toString() ?? 'PRESENT',
          )));
        attendanceLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() { attendanceLoading = false; attendanceError = e.toString(); });
    }
  }

  Future<void> _loadLeaves() async {
    setState(() { leaveLoading = true; leaveError = null; });
    try {
      final rows = await appState.api.listLeaveRequests();
      if (!mounted) return;
      setState(() { leaveRows = rows; leaveLoading = false; });
    } catch (e) {
      if (!mounted) return;
      setState(() { leaveLoading = false; leaveError = e.toString(); });
    }
  }

  Future<void> _chooseDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (picked == null) return;
    setState(() => selectedDate = picked);
    await _loadAttendance();
  }

  String _employeeName(String? id) {
    for (final user in appState.users) {
      if (user.id == id) return user.fullName;
    }
    return id ?? 'Employee';
  }

  Future<void> _saveAttendance(AppUser employee) async {
    final id = employee.id;
    setState(() => savingUsers.add(id));
    try {
      await appState.api.markHrAttendance({
        'userId': id,
        'attendanceDate': _date(selectedDate),
        'status': selectedStatuses[id] ?? 'PRESENT',
      });
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Attendance saved for ${employee.fullName}.')),
      );
      await _loadAttendance();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not save attendance: $e')),
      );
    } finally {
      if (mounted) setState(() => savingUsers.remove(id));
    }
  }

  Future<void> _reviewLeave(Map<String, dynamic> leave, String decision) async {
    final id = leave['id']?.toString() ?? '';
    if (id.isEmpty) return;
    final reason = TextEditingController();
    final accepted = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(decision == 'APPROVED' ? 'Approve leave?' : 'Reject leave?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${_employeeName(leave['userId']?.toString())}\n'
                '${leave['fromDate'] ?? ''} to ${leave['toDate'] ?? ''}'),
            const SizedBox(height: 12),
            TextField(
              controller: reason,
              minLines: 2,
              maxLines: 3,
              decoration: InputDecoration(
                labelText: decision == 'REJECTED'
                    ? 'Rejection reason (required)'
                    : 'Remarks (optional)',
                border: const OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () {
            if (decision == 'REJECTED' && reason.text.trim().isEmpty) return;
            Navigator.pop(ctx, true);
          }, child: Text(decision == 'APPROVED' ? 'Approve' : 'Reject')),
        ],
      ),
    );
    if (accepted != true) {
      reason.dispose();
      return;
    }
    setState(() => reviewingLeaves.add(id));
    try {
      await appState.api.decideLeaveRequest(id, decision, reason.text.trim());
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Leave request ${decision.toLowerCase()}.')),
      );
      await _loadLeaves();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not update leave request: $e')),
      );
    } finally {
      reason.dispose();
      if (mounted) setState(() => reviewingLeaves.remove(id));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('HR • Attendance & Leave'),
        bottom: TabBar(
          controller: tabs,
          tabs: const [
            Tab(icon: Icon(Icons.fact_check_outlined), text: 'Attendance'),
            Tab(icon: Icon(Icons.event_available_outlined), text: 'Leave Requests'),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: () {
              if (tabs.index == 0) _loadAttendance();
              else _loadLeaves();
            },
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: TabBarView(
        controller: tabs,
        children: [
          _attendanceTab(),
          _leaveTab(),
        ],
      ),
    );
  }

  Widget _attendanceTab() {
    final employees = appState.usersError == null
        ? (appState.users
            .where((u) => u.role != UserRole.client && u.active)
            .toList()
          ..sort((a, b) => a.fullName.compareTo(b.fullName)))
        : <AppUser>[];
    return RefreshIndicator(
      onRefresh: _loadAttendance,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          OutlinedButton.icon(
            onPressed: _chooseDate,
            icon: const Icon(Icons.calendar_month),
            label: Text('Attendance date: ${_date(selectedDate)}'),
          ),
          if (attendanceLoading || appState.usersLoading)
            const LinearProgressIndicator(),
          if (appState.usersError != null)
            ListTile(
              title: Text(appState.usersError!),
              trailing: TextButton(
                onPressed: _loadEmployees,
                child: const Text('Retry employees'),
              ),
            ),
          if (attendanceError != null)
            ListTile(
              title: Text(attendanceError!),
              trailing: TextButton(onPressed: _loadAttendance, child: const Text('Retry')),
            ),
          if (employees.isEmpty && !appState.usersLoading)
            const Padding(
              padding: EdgeInsets.all(20),
              child: Text('No employee records available. Refresh employee data or check access.'),
            ),
          for (final employee in employees)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(employee.fullName,
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    Text('${employee.employeeCode} • ${employee.department}'),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            value: selectedStatuses[employee.id] ?? 'PRESENT',
                            decoration: const InputDecoration(
                              labelText: 'Attendance status',
                              border: OutlineInputBorder(),
                              isDense: true,
                            ),
                            items: const [
                              DropdownMenuItem(value: 'PRESENT', child: Text('Present')),
                              DropdownMenuItem(value: 'ABSENT', child: Text('Absent')),
                              DropdownMenuItem(value: 'HALF_DAY', child: Text('Half day')),
                              DropdownMenuItem(value: 'ON_LEAVE', child: Text('On leave')),
                            ],
                            onChanged: (value) => setState(() {
                              selectedStatuses[employee.id] = value ?? 'PRESENT';
                            }),
                          ),
                        ),
                        const SizedBox(width: 8),
                        FilledButton(
                          onPressed: savingUsers.contains(employee.id)
                              ? null
                              : () => _saveAttendance(employee),
                          child: savingUsers.contains(employee.id)
                              ? const SizedBox(width: 16, height: 16,
                                  child: CircularProgressIndicator(strokeWidth: 2))
                              : const Text('Save'),
                        ),
                      ],
                    ),
                    if (attendanceRows.any((r) => r['userId']?.toString() == employee.id))
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text('Already recorded for this date',
                            style: Theme.of(context).textTheme.bodySmall),
                      ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _leaveTab() {
    final pending = leaveRows.where((r) => r['status']?.toString() == 'PENDING').toList();
    return RefreshIndicator(
      onRefresh: _loadLeaves,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          Text('Pending requests: ${pending.length}',
              style: Theme.of(context).textTheme.titleMedium),
          if (leaveLoading) const LinearProgressIndicator(),
          if (leaveError != null)
            ListTile(
              title: Text(leaveError!),
              trailing: TextButton(onPressed: _loadLeaves, child: const Text('Retry')),
            ),
          if (leaveRows.isEmpty && !leaveLoading)
            const Padding(
              padding: EdgeInsets.all(20),
              child: Text('No leave requests found.'),
            ),
          for (final leave in leaveRows)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(_employeeName(leave['userId']?.toString()),
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    Text('${leave['leaveType'] ?? 'Leave'} • ${leave['status'] ?? 'PENDING'}'),
                    Text('${leave['fromDate'] ?? ''} to ${leave['toDate'] ?? ''}'),
                    const SizedBox(height: 4),
                    Text(leave['reason']?.toString() ?? ''),
                    if ((leave['reviewReason'] ?? '').toString().isNotEmpty)
                      Text('HR remarks: ${leave['reviewReason']}'),
                    if (leave['status']?.toString() == 'PENDING') ...[
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: reviewingLeaves.contains(leave['id']?.toString())
                                  ? null
                                  : () => _reviewLeave(leave, 'REJECTED'),
                              child: const Text('Reject'),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: FilledButton(
                              onPressed: reviewingLeaves.contains(leave['id']?.toString())
                                  ? null
                                  : () => _reviewLeave(leave, 'APPROVED'),
                              child: const Text('Approve'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
