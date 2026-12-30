import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme_toggle_button.dart';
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
  bool reportLoading = false;
  String? reportError;
  DateTime reportFrom = DateTime(DateTime.now().year, DateTime.now().month, 1);
  DateTime reportTo = DateTime.now();
  List<Map<String, dynamic>> reportRows = [];
  String? attendanceError;
  String? leaveError;
  List<Map<String, dynamic>> attendanceRows = [];
  List<Map<String, dynamic>> leaveRows = [];
  final Map<String, String> selectedStatuses = {};
  final Set<String> savingUsers = {};
  final Set<String> reviewingLeaves = {};
  bool regularizationLoading = false;
  String? regularizationError;
  List<Map<String, dynamic>> regularizationRows = [];
  final Set<String> reviewingRegularizations = {};
  List<Map<String, dynamic>> leaveBalances = [];
  List<Map<String, dynamic>> leaveBalanceTransactions = [];
  bool leaveBalanceLoading = false;
  String? leaveBalanceError;
  String? balanceEmployeeId;
  String balanceType = 'CASUAL';
  final balanceYear = DateTime.now().year;
  final balanceDays = TextEditingController();
  bool savingBalance = false;

  @override
  void initState() {
    super.initState();
    tabs = TabController(length: 5, vsync: this);

    // Defer initial state changes and appState notifications until after the
    // first frame. This avoids notifying listeners while the route is still
    // being built by Navigator.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _loadAttendance();
      _loadLeaves();
      _loadRegularizations();
      _loadLeaveBalances();
      _loadReport();
      _loadEmployees();
    });
  }

  Future<void> _loadEmployees() async {
    await appState.refreshUsersRemote();
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    tabs.dispose();
    balanceDays.dispose();
    super.dispose();
  }

  String _date(DateTime value) =>
      '${value.year}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}';

  Future<void> _loadAttendance() async {
    setState(() {
      attendanceLoading = true;
      attendanceError = null;
    });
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
      setState(() {
        attendanceLoading = false;
        attendanceError = e.toString();
      });
    }
  }

  Future<void> _loadReport() async {
    setState(() {
      reportLoading = true;
      reportError = null;
    });
    try {
      final rows =
          await appState.api.listHrAttendanceRange(reportFrom, reportTo);
      if (!mounted) return;
      setState(() {
        reportRows = rows;
        reportLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        reportLoading = false;
        reportError = e.toString();
      });
    }
  }

  Future<void> _chooseReportRange() async {
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
      initialDateRange: DateTimeRange(start: reportFrom, end: reportTo),
    );
    if (range == null) return;
    setState(() {
      reportFrom = range.start;
      reportTo = range.end;
    });
    await _loadReport();
  }

  Future<void> _loadLeaves() async {
    setState(() {
      leaveLoading = true;
      leaveError = null;
    });
    try {
      final rows = await appState.api.listLeaveRequests();
      if (!mounted) return;
      setState(() {
        leaveRows = rows;
        leaveLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        leaveLoading = false;
        leaveError = e.toString();
      });
    }
  }

  Future<void> _loadLeaveBalances() async {
    setState(() { leaveBalanceLoading = true; leaveBalanceError = null; });
    try {
      final balances = await appState.api.listLeaveBalances(year: balanceYear);
      final transactions = await appState.api.listLeaveBalanceTransactions(year: balanceYear);
      if (!mounted) return;
      setState(() {
        leaveBalances = balances;
        leaveBalanceTransactions = transactions;
        leaveBalanceLoading = false;
        balanceEmployeeId ??= appState.users.isEmpty ? null : appState.users.first.id;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() { leaveBalanceError = e.toString(); leaveBalanceLoading = false; });
    }
  }

  Future<void> _saveLeaveBalance() async {
    final days = int.tryParse(balanceDays.text.trim());
    if (balanceEmployeeId == null || days == null || days < 0 || days > 365) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Select an employee and enter 0–365 entitlement days.')),
      );
      return;
    }
    setState(() => savingBalance = true);
    try {
      await appState.api.saveLeaveBalance({
        'userId': balanceEmployeeId,
        'year': balanceYear,
        'leaveType': balanceType,
        'entitledDays': days,
      });
      balanceDays.clear();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Annual leave entitlement saved.')),
      );
      await _loadLeaveBalances();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not save leave balance: $e')),
      );
    } finally {
      if (mounted) setState(() => savingBalance = false);
    }
  }

  Future<void> _loadRegularizations() async {
    setState(() { regularizationLoading = true; regularizationError = null; });
    try {
      final rows = await appState.api.listAttendanceRegularizationRequests();
      if (!mounted) return;
      setState(() { regularizationRows = rows; regularizationLoading = false; });
    } catch (e) {
      if (!mounted) return;
      setState(() { regularizationError = e.toString(); regularizationLoading = false; });
    }
  }

  Future<void> _reviewRegularization(Map<String, dynamic> item, String decision) async {
    final id = item['id']?.toString() ?? '';
    if (id.isEmpty) return;
    final remarks = TextEditingController();
    final accepted = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(decision == 'APPROVED' ? 'Approve correction?' : 'Reject correction?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${_employeeName(item['userId']?.toString())} • ${item['attendanceDate'] ?? ''}'),
            Text('Reason: ${item['reason'] ?? ''}'),
            const SizedBox(height: 12),
            TextField(
              controller: remarks, minLines: 2, maxLines: 3,
              decoration: InputDecoration(
                labelText: decision == 'REJECTED' ? 'Rejection reason (required)' : 'HR remarks (optional)',
                border: const OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              if (decision == 'REJECTED' && remarks.text.trim().isEmpty) return;
              Navigator.pop(ctx, true);
            },
            child: Text(decision == 'APPROVED' ? 'Approve' : 'Reject'),
          ),
        ],
      ),
    );
    if (accepted != true) { remarks.dispose(); return; }
    setState(() => reviewingRegularizations.add(id));
    try {
      await appState.api.decideAttendanceRegularization(id, decision, remarks.text.trim());
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Attendance correction ${decision.toLowerCase()}.')),
      );
      await _loadRegularizations();
      if (decision == 'APPROVED') await _loadAttendance();
      await _loadReport();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not review attendance correction: $e')),
      );
    } finally {
      remarks.dispose();
      if (mounted) setState(() => reviewingRegularizations.remove(id));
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
        title:
            Text(decision == 'APPROVED' ? 'Approve leave?' : 'Reject leave?'),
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
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () {
                if (decision == 'REJECTED' && reason.text.trim().isEmpty) {
                  return;
                }
                Navigator.pop(ctx, true);
              },
              child: Text(decision == 'APPROVED' ? 'Approve' : 'Reject')),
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
            Tab(
                icon: Icon(Icons.event_available_outlined),
                text: 'Leave Requests'),
            Tab(icon: Icon(Icons.assessment_outlined), text: 'Monthly Report'),
            Tab(icon: Icon(Icons.fact_check_outlined), text: 'Corrections'),
            Tab(icon: Icon(Icons.account_balance_wallet_outlined), text: 'Leave Balances'),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: () {
              if (tabs.index == 0) {
                _loadAttendance();
              } else if (tabs.index == 1)
                _loadLeaves();
              else if (tabs.index == 2)
                _loadReport();
              else if (tabs.index == 3)
                _loadRegularizations();
              else
                _loadLeaveBalances();
            },
            icon: const Icon(Icons.refresh),
          ),
          const KnrThemeToggleButton(),
        ],
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final availableWidth = constraints.maxWidth.isFinite
              ? constraints.maxWidth
              : MediaQuery.sizeOf(context).width;
          return SizedBox(
            width: availableWidth,
            child: TabBarView(
              controller: tabs,
              children: [
                SizedBox(width: availableWidth, child: _attendanceTab()),
                SizedBox(width: availableWidth, child: _leaveTab()),
                SizedBox(width: availableWidth, child: _reportTab()),
                SizedBox(width: availableWidth, child: _regularizationTab()),
                SizedBox(width: availableWidth, child: _leaveBalanceTab()),
              ],
            ),
          );
        },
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
              trailing: TextButton(
                  onPressed: _loadAttendance, child: const Text('Retry')),
            ),
          if (employees.isEmpty && !appState.usersLoading)
            const Padding(
              padding: EdgeInsets.all(20),
              child: Text(
                  'No employee records available. Refresh employee data or check access.'),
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
                              DropdownMenuItem(
                                  value: 'PRESENT', child: Text('Present')),
                              DropdownMenuItem(
                                  value: 'ABSENT', child: Text('Absent')),
                              DropdownMenuItem(
                                  value: 'HALF_DAY', child: Text('Half day')),
                              DropdownMenuItem(
                                  value: 'ON_LEAVE', child: Text('On leave')),
                            ],
                            onChanged: (value) => setState(() {
                              selectedStatuses[employee.id] =
                                  value ?? 'PRESENT';
                            }),
                          ),
                        ),
                        const SizedBox(width: 8),
                        FilledButton(
                          onPressed: savingUsers.contains(employee.id)
                              ? null
                              : () => _saveAttendance(employee),
                          child: savingUsers.contains(employee.id)
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child:
                                      CircularProgressIndicator(strokeWidth: 2))
                              : const Text('Save'),
                        ),
                      ],
                    ),
                    if (attendanceRows
                        .any((r) => r['userId']?.toString() == employee.id))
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

  String _csvCell(String value) {
    final safe = RegExp(r'^[=+@-]').hasMatch(value) ? "'$value" : value;
    return '"${safe.replaceAll('"', '""')}"';
  }

  Future<void> _copyReportCsv() async {
    final rows = <String>['Date,Employee ID,Employee Name,Status'];
    for (final record in reportRows) {
      final id = record['userId']?.toString() ?? '';
      rows.add([
        _csvCell(record['attendanceDate']?.toString() ?? ''),
        _csvCell(id),
        _csvCell(_employeeName(id)),
        _csvCell(record['status']?.toString() ?? ''),
      ].join(','));
    }
    await Clipboard.setData(ClipboardData(text: rows.join('\n')));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
          content:
              Text('Attendance CSV copied. Paste it into Excel or Sheets.')),
    );
  }

  Widget _reportTab() {
    final counts = <String, int>{
      'PRESENT': 0,
      'ABSENT': 0,
      'HALF_DAY': 0,
      'ON_LEAVE': 0,
    };
    for (final row in reportRows) {
      final status = row['status']?.toString().toUpperCase() ?? '';
      if (counts.containsKey(status)) counts[status] = counts[status]! + 1;
    }
    final employeeIds =
        reportRows.map((r) => r['userId']?.toString() ?? '').toSet();
    return RefreshIndicator(
      onRefresh: _loadReport,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          OutlinedButton.icon(
            onPressed: _chooseReportRange,
            icon: const Icon(Icons.date_range),
            label: Text('Period: ${_date(reportFrom)} to ${_date(reportTo)}'),
          ),
          if (reportLoading) const LinearProgressIndicator(),
          if (reportError != null)
            ListTile(
              title: Text(reportError!),
              trailing: TextButton(
                  onPressed: _loadReport, child: const Text('Retry')),
            ),
          const SizedBox(height: 12),
          Text('Attendance summary',
              style: Theme.of(context).textTheme.titleLarge),
          Text(
              '${employeeIds.length} employees • ${reportRows.length} recorded days'),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _reportCount('Present', counts['PRESENT']!),
              _reportCount('Absent', counts['ABSENT']!),
              _reportCount('Half day', counts['HALF_DAY']!),
              _reportCount('On leave', counts['ON_LEAVE']!),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Text('Employee-wise records',
                    style: Theme.of(context).textTheme.titleMedium),
              ),
              OutlinedButton.icon(
                onPressed:
                    reportRows.isEmpty || reportLoading ? null : _copyReportCsv,
                icon: const Icon(Icons.copy),
                label: const Text('Copy CSV'),
              ),
            ],
          ),
          if (reportRows.isEmpty && !reportLoading && reportError == null)
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text('No attendance records exist for this period.'),
            ),
          for (final row in reportRows)
            Card(
              child: ListTile(
                title: Text(_employeeName(row['userId']?.toString())),
                subtitle: Text(row['attendanceDate']?.toString() ?? ''),
                trailing: Text(row['status']?.toString() ?? ''),
              ),
            ),
        ],
      ),
    );
  }

  Widget _reportCount(String label, int count) => Chip(
        label: Text('$label: $count'),
        avatar: const Icon(Icons.circle, size: 10),
      );


  Widget _regularizationTab() {
    final pending = regularizationRows
        .where((r) => r['status']?.toString() == 'PENDING').toList();
    return RefreshIndicator(
      onRefresh: _loadRegularizations,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          Text('Pending correction requests: ${pending.length}',
              style: Theme.of(context).textTheme.titleMedium),
          if (regularizationLoading) const LinearProgressIndicator(),
          if (regularizationError != null)
            ListTile(
              title: Text(regularizationError!),
              trailing: TextButton(
                onPressed: _loadRegularizations,
                child: const Text('Retry'),
              ),
            ),
          if (regularizationRows.isEmpty && !regularizationLoading)
            const Padding(
              padding: EdgeInsets.all(20),
              child: Text('No attendance correction requests found.'),
            ),
          for (final item in regularizationRows)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(_employeeName(item['userId']?.toString()),
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    Text('${item['attendanceDate'] ?? ''} • ${item['status'] ?? 'PENDING'}'),
                    Text('Requested check-in: ${item['requestedCheckIn'] ?? 'Unchanged'}'),
                    Text('Requested check-out: ${item['requestedCheckOut'] ?? 'Unchanged'}'),
                    const SizedBox(height: 4),
                    Text('Reason: ${item['reason'] ?? ''}'),
                    if ((item['reviewerRemarks'] ?? '').toString().isNotEmpty)
                      Text('HR remarks: ${item['reviewerRemarks']}'),
                    if (item['status']?.toString() == 'PENDING') ...[
                      const SizedBox(height: 10),
                      Row(children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: reviewingRegularizations.contains(item['id']?.toString())
                                ? null : () => _reviewRegularization(item, 'REJECTED'),
                            child: const Text('Reject'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: FilledButton(
                            onPressed: reviewingRegularizations.contains(item['id']?.toString())
                                ? null : () => _reviewRegularization(item, 'APPROVED'),
                            child: const Text('Approve'),
                          ),
                        ),
                      ]),
                    ],
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }


  Widget _leaveBalanceTab() {
    final employees = appState.users
        .where((u) => u.role != UserRole.client && u.active)
        .toList()
      ..sort((a, b) => a.fullName.compareTo(b.fullName));
    return RefreshIndicator(
      onRefresh: _loadLeaveBalances,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          Text('Configure annual entitlement • $balanceYear',
              style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            value: employees.any((u) => u.id == balanceEmployeeId)
                ? balanceEmployeeId : null,
            decoration: const InputDecoration(labelText: 'Employee', border: OutlineInputBorder()),
            items: employees.map((u) => DropdownMenuItem(value: u.id, child: Text(u.fullName))).toList(),
            onChanged: savingBalance ? null : (v) => setState(() => balanceEmployeeId = v),
          ),
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(
            value: balanceType,
            decoration: const InputDecoration(labelText: 'Leave type', border: OutlineInputBorder()),
            items: const [
              DropdownMenuItem(value: 'CASUAL', child: Text('Casual leave')),
              DropdownMenuItem(value: 'SICK', child: Text('Sick leave')),
              DropdownMenuItem(value: 'EARNED', child: Text('Earned leave')),
            ],
            onChanged: savingBalance ? null : (v) => setState(() => balanceType = v ?? 'CASUAL'),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: balanceDays,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Annual entitled days',
              hintText: 'Enter the approved company policy allowance',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 10),
          FilledButton.icon(
            onPressed: savingBalance ? null : _saveLeaveBalance,
            icon: savingBalance
                ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.save_outlined),
            label: const Text('Save entitlement'),
          ),
          const SizedBox(height: 24),
          Text('Configured balances', style: Theme.of(context).textTheme.titleLarge),
          if (leaveBalanceLoading) const LinearProgressIndicator(),
          if (leaveBalanceError != null)
            ListTile(title: Text(leaveBalanceError!),
              trailing: TextButton(onPressed: _loadLeaveBalances, child: const Text('Retry'))),
          if (leaveBalances.isEmpty && !leaveBalanceLoading)
            const Padding(
              padding: EdgeInsets.all(12),
              child: Text('No leave entitlements configured for this year.'),
            ),
          for (final balance in leaveBalances)
            Card(child: ListTile(
              title: Text('${_employeeName(balance['userId']?.toString())} • ${balance['leaveType'] ?? ''}'),
              subtitle: Text('Entitled: ${balance['entitledDays'] ?? 0} • Used: ${balance['usedDays'] ?? 0}'),
              trailing: Text('${balance['remainingDays'] ?? 0} remaining'),
            )),
          const Divider(height: 32),
          Text('Balance transaction history', style: Theme.of(context).textTheme.titleLarge),
          if (leaveBalanceTransactions.isEmpty && !leaveBalanceLoading)
            const Padding(
              padding: EdgeInsets.all(12),
              child: Text('No leave balance deductions recorded yet.'),
            ),
          for (final tx in leaveBalanceTransactions)
            ListTile(
              dense: true,
              leading: const Icon(Icons.history),
              title: Text('${_employeeName(tx['userId']?.toString())} • ${tx['leaveType'] ?? ''} • ${tx['daysChanged'] ?? 0} days'),
              subtitle: Text('${tx['description'] ?? ''}'),
              trailing: Text('${tx['balanceAfter'] ?? 0} left'),
            ),
        ],
      ),
    );
  }

  Widget _leaveTab() {
    final pending =
        leaveRows.where((r) => r['status']?.toString() == 'PENDING').toList();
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
              trailing: TextButton(
                  onPressed: _loadLeaves, child: const Text('Retry')),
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
                    Text(
                        '${leave['leaveType'] ?? 'Leave'} • ${leave['status'] ?? 'PENDING'}'),
                    Text(
                        '${leave['fromDate'] ?? ''} to ${leave['toDate'] ?? ''}'),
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
                              onPressed: reviewingLeaves
                                      .contains(leave['id']?.toString())
                                  ? null
                                  : () => _reviewLeave(leave, 'REJECTED'),
                              child: const Text('Reject'),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: FilledButton(
                              onPressed: reviewingLeaves
                                      .contains(leave['id']?.toString())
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
