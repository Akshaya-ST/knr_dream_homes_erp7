import 'package:flutter/material.dart';

import '../../core/theme_toggle_button.dart';
import '../../data/app_state.dart';

class EmployeeLeaveScreen extends StatefulWidget {
  const EmployeeLeaveScreen({super.key});

  @override
  State<EmployeeLeaveScreen> createState() => _EmployeeLeaveScreenState();
}

class _EmployeeLeaveScreenState extends State<EmployeeLeaveScreen> {
  final reason = TextEditingController();
  String leaveType = 'CASUAL';
  DateTime? fromDate;
  DateTime? toDate;
  bool loading = false;
  bool submitting = false;
  String? error;
  List<Map<String, dynamic>> requests = [];
  List<Map<String, dynamic>> leaveBalances = [];
  List<Map<String, dynamic>> balanceTransactions = [];
  List<Map<String, dynamic>> attendanceRows = [];
  DateTime attendanceMonth =
      DateTime(DateTime.now().year, DateTime.now().month);
  String? attendanceError;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    reason.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final rows = await appState.api.listLeaveRequests();
      final balances = await appState.api.listLeaveBalances();
      final transactions = await appState.api.listLeaveBalanceTransactions();
      final userId = appState.currentUser?.id;
      List<Map<String, dynamic>> ownAttendance = [];
      String? ownAttendanceError;
      try {
        final start = DateTime(attendanceMonth.year, attendanceMonth.month, 1);
        final end =
            DateTime(attendanceMonth.year, attendanceMonth.month + 1, 0);
        ownAttendance = await appState.api.listMyAttendance(start, end);
      } catch (e) {
        ownAttendanceError = e.toString();
      }
      if (!mounted) return;
      setState(() {
        requests =
            rows.where((r) => r['userId']?.toString() == userId).toList();
        leaveBalances = balances;
        balanceTransactions = transactions;
        attendanceRows = ownAttendance;
        attendanceError = ownAttendanceError;
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        loading = false;
        error = e.toString();
      });
    }
  }

  int _attendanceCount(String status) => attendanceRows
      .where((row) => row['status']?.toString().toUpperCase() == status)
      .length;

  Future<void> _chooseAttendanceMonth() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: attendanceMonth,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
      initialDatePickerMode: DatePickerMode.year,
    );
    if (picked == null) return;
    setState(() => attendanceMonth = DateTime(picked.year, picked.month));
    await _load();
  }

  Future<void> _chooseDate(bool start) async {
    final initial = start
        ? (fromDate ?? DateTime.now())
        : (toDate ?? fromDate ?? DateTime.now());
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (picked == null) return;
    setState(() {
      if (start) {
        fromDate = picked;
        if (toDate != null && toDate!.isBefore(picked)) toDate = picked;
      } else {
        toDate = picked;
      }
    });
  }

  String _date(DateTime? value) => value == null
      ? 'Select date'
      : '${value.year}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}';

  Future<void> _submit() async {
    if (fromDate == null || toDate == null) {
      setState(() => error = 'Select both leave dates.');
      return;
    }
    if (toDate!.isBefore(fromDate!)) {
      setState(() => error = 'End date cannot be before start date.');
      return;
    }
    if (reason.text.trim().isEmpty) {
      setState(() => error = 'Enter a reason for the leave request.');
      return;
    }
    setState(() {
      submitting = true;
      error = null;
    });
    try {
      await appState.api.applyLeaveRequest({
        'leaveType': leaveType,
        'fromDate': _date(fromDate),
        'toDate': _date(toDate),
        'reason': reason.text.trim(),
      });
      reason.clear();
      if (!mounted) return;
      setState(() {
        submitting = false;
        fromDate = null;
        toDate = null;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Leave request submitted to HR.')),
      );
      await _load();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        submitting = false;
        error = e.toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Leave Requests'),
        actions: const [KnrThemeToggleButton()],
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            Text('My leave balance', style: Theme.of(context).textTheme.titleLarge),
            if (leaveBalances.isEmpty && !loading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Text('Your annual leave balances have not yet been configured by HR.'),
              ),
            for (final balance in leaveBalances)
              Card(child: ListTile(
                leading: const Icon(Icons.account_balance_wallet_outlined),
                title: Text('${balance['leaveType'] ?? 'Leave'}'),
                subtitle: Text('Entitled: ${balance['entitledDays'] ?? 0} • Used: ${balance['usedDays'] ?? 0}'),
                trailing: Text('${balance['remainingDays'] ?? ((int.tryParse('${balance['entitledDays']}') ?? 0) - (int.tryParse('${balance['usedDays']}') ?? 0))} left',
                    style: const TextStyle(fontWeight: FontWeight.w700)),
              )),
            if (balanceTransactions.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text('Recent balance transactions', style: Theme.of(context).textTheme.titleMedium),
              for (final tx in balanceTransactions.take(5))
                ListTile(
                  dense: true,
                  leading: const Icon(Icons.history),
                  title: Text('${tx['leaveType'] ?? ''} • ${tx['daysChanged'] ?? 0} days'),
                  subtitle: Text('${tx['description'] ?? ''}'),
                  trailing: Text('${tx['balanceAfter'] ?? ''} left'),
                ),
            ],
            const Divider(height: 32),
            Text('Apply for leave',
                style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: leaveType,
              decoration: const InputDecoration(
                  labelText: 'Leave type', border: OutlineInputBorder()),
              items: const [
                DropdownMenuItem(value: 'CASUAL', child: Text('Casual leave')),
                DropdownMenuItem(value: 'SICK', child: Text('Sick leave')),
                DropdownMenuItem(value: 'EARNED', child: Text('Earned leave')),
                DropdownMenuItem(value: 'UNPAID', child: Text('Unpaid leave')),
                DropdownMenuItem(value: 'OTHER', child: Text('Other')),
              ],
              onChanged: submitting
                  ? null
                  : (v) => setState(() => leaveType = v ?? 'CASUAL'),
            ),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(
                  child: OutlinedButton.icon(
                onPressed: submitting ? null : () => _chooseDate(true),
                icon: const Icon(Icons.calendar_today),
                label: Text('From: ${_date(fromDate)}'),
              )),
              const SizedBox(width: 8),
              Expanded(
                  child: OutlinedButton.icon(
                onPressed: submitting ? null : () => _chooseDate(false),
                icon: const Icon(Icons.event),
                label: Text('To: ${_date(toDate)}'),
              )),
            ]),
            const SizedBox(height: 10),
            TextField(
              controller: reason,
              minLines: 2,
              maxLines: 4,
              decoration: const InputDecoration(
                labelText: 'Reason',
                alignLabelWithHint: true,
                border: OutlineInputBorder(),
              ),
            ),
            if (error != null)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text(error!, style: const TextStyle(color: Colors.red)),
              ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: submitting ? null : _submit,
              icon: submitting
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.send),
              label:
                  Text(submitting ? 'Submitting...' : 'Submit leave request'),
            ),
            const Divider(height: 32),
            Row(
              children: [
                Expanded(
                  child: Text('My monthly attendance',
                      style: Theme.of(context).textTheme.titleLarge),
                ),
                TextButton.icon(
                  onPressed: _chooseAttendanceMonth,
                  icon: const Icon(Icons.calendar_month),
                  label: Text(
                      '${attendanceMonth.year}-${attendanceMonth.month.toString().padLeft(2, '0')}'),
                ),
              ],
            ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                Chip(label: Text('Present: ${_attendanceCount('PRESENT')}')),
                Chip(label: Text('Absent: ${_attendanceCount('ABSENT')}')),
                Chip(label: Text('Half day: ${_attendanceCount('HALF_DAY')}')),
                Chip(label: Text('On leave: ${_attendanceCount('ON_LEAVE')}')),
              ],
            ),
            const SizedBox(height: 8),
            if (attendanceError != null)
              ListTile(
                title: Text(attendanceError!),
                trailing:
                    TextButton(onPressed: _load, child: const Text('Retry')),
              )
            else if (attendanceRows.isEmpty)
              const Padding(
                padding: EdgeInsets.all(12),
                child:
                    Text('No attendance records found for the last 30 days.'),
              )
            else
              for (final record in attendanceRows)
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.fact_check_outlined),
                    title: Text(record['attendanceDate']?.toString() ?? ''),
                    subtitle: Text(record['remarks']?.toString() ?? ''),
                    trailing: Text(record['status']?.toString() ?? ''),
                  ),
                ),
            const Divider(height: 32),
            Text('My request history',
                style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            if (loading && requests.isEmpty)
              const Center(
                  child: Padding(
                padding: EdgeInsets.all(24),
                child: CircularProgressIndicator(),
              ))
            else if (error != null && requests.isEmpty)
              ListTile(
                title: Text(error!),
                trailing:
                    TextButton(onPressed: _load, child: const Text('Retry')),
              )
            else if (requests.isEmpty)
              const Padding(
                padding: EdgeInsets.all(18),
                child: Text('You have not submitted any leave requests.'),
              )
            else
              for (final request in requests)
                Card(
                  child: ListTile(
                    title: Text(
                        '${request['leaveType'] ?? 'Leave'} • ${request['status'] ?? 'PENDING'}'),
                    subtitle: Text(
                      '${request['fromDate'] ?? ''} to ${request['toDate'] ?? ''}\n'
                      '${request['reason'] ?? ''}'
                      '${(request['reviewReason'] ?? '').toString().isEmpty ? '' : '\nHR: ${request['reviewReason']}'}',
                    ),
                    isThreeLine: true,
                    trailing: const Icon(Icons.event_note),
                  ),
                ),
          ],
        ),
      ),
    );
  }
}
