import 'package:flutter/material.dart';

import '../../core/theme_toggle_button.dart';
import '../../data/app_state.dart';
import '../../data/api_client.dart';

class ProjectReportsScreen extends StatefulWidget {
  const ProjectReportsScreen({super.key, required this.project});
  final Map<String, dynamic> project;

  @override
  State<ProjectReportsScreen> createState() => _ProjectReportsScreenState();
}

class _ProjectReportsScreenState extends State<ProjectReportsScreen> {
  bool _loadingReport = true;
  bool _loadingTimesheets = true;
  String? _reportError;
  String? _timesheetError;
  Map<String, dynamic> _report = {};
  List<Map<String, dynamic>> _timesheets = [];
  late DateTime _from;
  late DateTime _to;

  String get _projectId => widget.project['id'].toString();
  String _date(DateTime value) => value.toIso8601String().substring(0, 10);

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _from = DateTime(now.year, now.month, 1);
    _to = now;
    _loadAll();
  }

  Future<void> _loadAll() async {
    await Future.wait([_loadReport(), _loadTimesheets()]);
  }

  Future<void> _loadReport() async {
    setState(() { _loadingReport = true; _reportError = null; });
    try {
      final result = await appState.api.getProjectReport(_projectId, from: _from, to: _to);
      if (mounted) setState(() => _report = result);
    } on ApiException catch (e) {
      if (mounted) setState(() => _reportError = e.message);
    } catch (_) {
      if (mounted) setState(() => _reportError = 'Unable to load the project report.');
    } finally {
      if (mounted) setState(() => _loadingReport = false);
    }
  }

  Future<void> _loadTimesheets() async {
    setState(() { _loadingTimesheets = true; _timesheetError = null; });
    try {
      final rows = await appState.api.listProjectTimesheets(_projectId);
      if (mounted) setState(() => _timesheets = rows);
    } on ApiException catch (e) {
      if (mounted) setState(() => _timesheetError = e.message);
    } catch (_) {
      if (mounted) setState(() => _timesheetError = 'Unable to load submitted timesheets.');
    } finally {
      if (mounted) setState(() => _loadingTimesheets = false);
    }
  }

  Future<void> _pickRange({required bool start}) async {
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
    await _loadReport();
  }

  Future<void> _review(Map<String, dynamic> sheet, String status) async {
    final remarks = TextEditingController();
    final approved = status == 'APPROVED';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(approved ? 'Approve timesheet' : 'Reject timesheet'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          Text('${sheet['employeeName'] ?? 'Employee'} • ${sheet['periodStart']} to ${sheet['periodEnd']}'),
          const SizedBox(height: 12),
          TextField(
            controller: remarks,
            maxLines: 3,
            maxLength: 2000,
            decoration: InputDecoration(
              labelText: approved ? 'Remarks (optional)' : 'Reason for rejection (required)',
              border: const OutlineInputBorder(),
            ),
          ),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
          FilledButton(onPressed: () {
            if (!approved && remarks.text.trim().isEmpty) return;
            Navigator.pop(dialogContext, true);
          }, child: Text(approved ? 'Approve' : 'Reject')),
        ],
      ),
    );
    if (confirmed != true) { remarks.dispose(); return; }
    try {
      await appState.api.reviewTimesheet(
        int.parse(sheet['id'].toString()), status, remarks.text.trim(),
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Timesheet ${status.toLowerCase()}.')),
        );
        await _loadTimesheets();
      }
    } on ApiException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      remarks.dispose();
    }
  }

  int _int(dynamic value) => value is num ? value.round() : int.tryParse(value?.toString() ?? '') ?? 0;
  String _money(dynamic value) => '₹${_int(value).toString()}';

  Widget _metric(String label, String value, IconData icon) => Card(
    child: Padding(
      padding: const EdgeInsets.all(14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, size: 20),
        const SizedBox(height: 10),
        Text(value, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
        Text(label, style: const TextStyle(fontSize: 12, color: Colors.black54)),
      ]),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.project['name']?.toString() ?? 'Project reports'),
          bottom: const TabBar(tabs: [
            Tab(icon: Icon(Icons.assessment_outlined), text: 'Project report'),
            Tab(icon: Icon(Icons.fact_check_outlined), text: 'Timesheet approvals'),
          ]),
          actions: const [KnrThemeToggleButton()],
        ),
        body: TabBarView(children: [_buildReport(), _buildTimesheets()]),
      ),
    );
  }

  Widget _buildReport() {
    final milestones = (_report['milestones'] as List? ?? []).whereType<Map<String, dynamic>>().toList();
    final risks = (_report['risks'] as List? ?? []).whereType<Map<String, dynamic>>().toList();
    final allocations = (_report['resourceAllocations'] as List? ?? []).whereType<Map<String, dynamic>>().toList();
    final transactions = (_report['financeTransactions'] as List? ?? []).whereType<Map<String, dynamic>>().toList();
    return RefreshIndicator(
      onRefresh: _loadReport,
      child: ListView(padding: const EdgeInsets.all(16), children: [
        Row(children: [
          Expanded(child: OutlinedButton(onPressed: _loadingReport ? null : () => _pickRange(start: true), child: Text('From: ${_date(_from)}'))),
          const SizedBox(width: 8),
          Expanded(child: OutlinedButton(onPressed: _loadingReport ? null : () => _pickRange(start: false), child: Text('To: ${_date(_to)}'))),
        ]),
        if (_loadingReport) const LinearProgressIndicator(),
        if (_reportError != null) Card(child: ListTile(leading: const Icon(Icons.error_outline), title: Text(_reportError!))),
        if (!_loadingReport && _reportError == null) ...[
          GridView.count(
            crossAxisCount: MediaQuery.of(context).size.width > 700 ? 4 : 2,
            shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 8, mainAxisSpacing: 8, childAspectRatio: 1.55,
            children: [
              _metric('Tasks', '${_int(_report['taskCount'])}', Icons.task_outlined),
              _metric('Completed', '${_int(_report['completedTasks'])}', Icons.task_alt),
              _metric('Overdue', '${_int(_report['overdueTasks'])}', Icons.warning_amber_outlined),
              _metric('Avg. progress', '${_report['averageTaskProgress'] ?? 0}%', Icons.trending_up),
              _metric('Worklog hours', '${_report['totalWorklogHours'] ?? 0}', Icons.schedule),
              _metric('Milestones', '${milestones.length}', Icons.flag_outlined),
              _metric('Open risks', '${risks.where((r) => !['RESOLVED','CLOSED'].contains(r['status'])).length}', Icons.shield_outlined),
              _metric('Resources', '${allocations.length}', Icons.groups_outlined),
            ],
          ),
          const SizedBox(height: 16),
          Card(child: Column(children: [
            ListTile(title: const Text('Approved finance movement'), subtitle: const Text('Only approved transactions in the selected period are included.')),
            ListTile(title: const Text('Approved income'), trailing: Text(_money(_report['approvedIncome']))),
            ListTile(title: const Text('Approved expenses'), trailing: Text(_money(_report['approvedExpenses']))),
            ListTile(title: const Text('Net cash movement'), trailing: Text(_money(_report['netCashMovement']))),
          ])),
          _section('Milestones', milestones, (row) => '${row['title']} • ${row['status']} • ${row['progress']}%'),
          _section('Risk register', risks, (row) => '${row['title']} • ${row['status']} • Score ${_int(row['likelihood']) * _int(row['impact'])}'),
          _section('Resource allocations', allocations, (row) => '${row['userId']} • ${row['allocationPercent']}% • ${row['startDate']} to ${row['endDate']}'),
          _section('Finance transactions', transactions, (row) => '${row['txnDate']} • ${row['title']} • ${_money(row['amount'])} • ${row['status']}'),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Text('Report values are calculated from records currently stored in the ERP. Worklog hours are employee-entered records; finance totals include approved transactions only. This report is an operational summary, not an audited financial statement.', style: TextStyle(fontSize: 12, color: Colors.black54)),
          ),
        ],
      ]),
    );
  }

  Widget _section(String title, List<Map<String, dynamic>> rows, String Function(Map<String, dynamic>) label) => Card(
    child: ExpansionTile(
      title: Text('$title (${rows.length})'),
      children: rows.isEmpty
        ? [const ListTile(title: Text('No records available.'))]
        : rows.map((row) => ListTile(dense: true, title: Text(label(row)))).toList(),
    ),
  );

  Widget _buildTimesheets() {
    final pending = _timesheets.where((row) => row['status'] == 'SUBMITTED').toList();
    return RefreshIndicator(
      onRefresh: _loadTimesheets,
      child: _loadingTimesheets
        ? const Center(child: CircularProgressIndicator())
        : ListView(padding: const EdgeInsets.all(16), children: [
            if (_timesheetError != null) Card(child: ListTile(title: Text(_timesheetError!))),
            Card(child: ListTile(
              title: const Text('Awaiting review'),
              trailing: Text('${pending.length}', style: Theme.of(context).textTheme.headlineSmall),
            )),
            if (_timesheets.isEmpty) const Card(child: ListTile(title: Text('No timesheets have been submitted for this project.'))),
            ..._timesheets.map((sheet) => Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(sheet['employeeName']?.toString() ?? 'Employee', style: const TextStyle(fontWeight: FontWeight.w700)),
                  Text('${sheet['periodStart']} to ${sheet['periodEnd']} • ${sheet['entryCount'] ?? 0} entries • ${sheet['totalHours'] ?? 0} hours'),
                  const SizedBox(height: 6),
                  Text('Status: ${sheet['status']}'),
                  if ((sheet['remarks']?.toString() ?? '').isNotEmpty) Text('Remarks: ${sheet['remarks']}'),
                  if (sheet['status'] == 'SUBMITTED') Wrap(spacing: 8, children: [
                    OutlinedButton.icon(onPressed: () => _review(sheet, 'REJECTED'), icon: const Icon(Icons.close), label: const Text('Reject')),
                    FilledButton.icon(onPressed: () => _review(sheet, 'APPROVED'), icon: const Icon(Icons.check), label: const Text('Approve')),
                  ]),
                ]),
              ),
            )),
          ]),
    );
  }
}
