import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../../data/app_state.dart';
import '../../models/models.dart';

class HrOperationsScreen extends StatefulWidget {
  const HrOperationsScreen({super.key});
  @override
  State<HrOperationsScreen> createState() => _HrOperationsScreenState();
}

class _HrOperationsScreenState extends State<HrOperationsScreen>
    with SingleTickerProviderStateMixin {
  late final TabController tabs;
  bool loading = false;
  String? error;
  List<Map<String, dynamic>> shifts = [];
  List<Map<String, dynamic>> payroll = [];
  List<Map<String, dynamic>> documents = [];
  DateTime from = DateTime.now();
  DateTime to = DateTime.now().add(const Duration(days: 30));

  bool get canManage => appState.currentUser?.role == UserRole.hrAdmin;

  @override
  void initState() {
    super.initState();
    tabs = TabController(length: 3, vsync: this);
    _load();
  }

  @override
  void dispose() { tabs.dispose(); super.dispose(); }

  Future<void> _load() async {
    setState(() { loading = true; error = null; });
    try {
      final values = await Future.wait([
        appState.api.listHrShifts(from, to),
        appState.api.listEmployeePayroll(),
        appState.api.listEmployeeDocuments(),
      ]);
      if (!mounted) return;
      setState(() {
        shifts = values[0];
        payroll = values[1];
        documents = values[2];
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() { loading = false; error = e.toString(); });
    }
  }

  void _message(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _addShift() async {
    if (appState.users.isEmpty) await appState.refreshUsersRemote();
    final employees = appState.users.where((u) => u.active && u.role != UserRole.client && (canManage || u.id == appState.currentUser?.id)).toList();
    if (!mounted || employees.isEmpty) { _message('No active employees are available.'); return; }
    String userId = employees.first.id;
    String name = 'General';
    DateTime day = DateTime.now();
    TimeOfDay start = const TimeOfDay(hour: 9, minute: 0);
    TimeOfDay end = const TimeOfDay(hour: 18, minute: 0);
    final breakCtrl = TextEditingController(text: '60');
    final notesCtrl = TextEditingController();
    String? dialogError;
    await showDialog<void>(context: context, builder: (ctx) => StatefulBuilder(
      builder: (ctx, setDialog) => AlertDialog(
        title: const Text('Assign employee shift'),
        content: SizedBox(width: 440, child: SingleChildScrollView(child: Column(
          mainAxisSize: MainAxisSize.min, children: [
            DropdownButtonFormField<String>(value: userId, isExpanded: true,
              decoration: const InputDecoration(labelText: 'Employee'),
              items: employees.map((u) => DropdownMenuItem(value: u.id, child: Text(u.fullName))).toList(),
              onChanged: (v) => setDialog(() => userId = v ?? userId)),
            TextFormField(initialValue: name, decoration: const InputDecoration(labelText: 'Shift name'),
              onChanged: (v) => name = v),
            ListTile(contentPadding: EdgeInsets.zero, title: Text('Date: ${day.toLocal().toString().substring(0,10)}'),
              trailing: const Icon(Icons.calendar_month), onTap: () async {
                final picked = await showDatePicker(context: ctx, initialDate: day,
                  firstDate: DateTime.now().subtract(const Duration(days: 365)),
                  lastDate: DateTime.now().add(const Duration(days: 365)));
                if (picked != null) setDialog(() => day = picked);
              }),
            Row(children: [
              Expanded(child: TextButton(onPressed: () async {
                final v = await showTimePicker(context: ctx, initialTime: start);
                if (v != null) setDialog(() => start = v);
              }, child: Text('Start: ${start.format(ctx)}'))),
              Expanded(child: TextButton(onPressed: () async {
                final v = await showTimePicker(context: ctx, initialTime: end);
                if (v != null) setDialog(() => end = v);
              }, child: Text('End: ${end.format(ctx)}'))),
            ]),
            TextField(controller: breakCtrl, keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Break minutes')),
            TextField(controller: notesCtrl, decoration: const InputDecoration(labelText: 'Notes')),
            if (dialogError != null) Text(dialogError!, style: const TextStyle(color: Colors.red)),
          ],
        ))),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(onPressed: () async {
            try {
              await appState.api.createHrShift({
                'userId': userId, 'shiftName': name.trim(),
                'shiftDate': day.toIso8601String().substring(0,10),
                'startTime': '${start.hour.toString().padLeft(2,'0')}:${start.minute.toString().padLeft(2,'0')}:00',
                'endTime': '${end.hour.toString().padLeft(2,'0')}:${end.minute.toString().padLeft(2,'0')}:00',
                'breakMinutes': int.parse(breakCtrl.text), 'notes': notesCtrl.text.trim(),
              });
              if (ctx.mounted) Navigator.pop(ctx);
              await _load();
            } catch (e) { setDialog(() => dialogError = e.toString()); }
          }, child: const Text('Assign')),
        ],
      ),
    ));
    breakCtrl.dispose(); notesCtrl.dispose();
  }

  Future<void> _configureSalaryStructure() async {
    if (appState.users.isEmpty) await appState.refreshUsersRemote();
    final employees = appState.users.where((u) => u.active && u.role != UserRole.client).toList();
    if (!mounted || employees.isEmpty) { _message('No active employees are available.'); return; }
    String userId = employees.first.id;
    final basic = TextEditingController();
    final allowances = TextEditingController(text: '0');
    final deductions = TextEditingController(text: '0');
    DateTime effective = DateTime.now();
    String? dialogError;
    await showDialog<void>(context: context, builder: (ctx) => StatefulBuilder(
      builder: (ctx, setDialog) => AlertDialog(
        title: const Text('Employee salary structure'),
        content: SizedBox(width: 440, child: SingleChildScrollView(child: Column(
          mainAxisSize: MainAxisSize.min, children: [
            DropdownButtonFormField<String>(value: userId, isExpanded: true,
              decoration: const InputDecoration(labelText: 'Employee'),
              items: employees.map((u) => DropdownMenuItem(value: u.id, child: Text(u.fullName))).toList(),
              onChanged: (v) => setDialog(() => userId = v ?? userId)),
            TextField(controller: basic, keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Monthly basic pay (₹)')),
            TextField(controller: allowances, keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Default monthly allowances (₹)')),
            TextField(controller: deductions, keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Default monthly deductions (₹)')),
            ListTile(contentPadding: EdgeInsets.zero,
              title: Text('Effective from: ${effective.toIso8601String().substring(0,10)}'),
              trailing: const Icon(Icons.calendar_month),
              onTap: () async {
                final picked = await showDatePicker(context: ctx, initialDate: effective,
                  firstDate: DateTime(2000), lastDate: DateTime(2100));
                if (picked != null) setDialog(() => effective = picked);
              }),
            if (dialogError != null) Text(dialogError!, style: const TextStyle(color: Colors.red)),
          ],
        ))),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(onPressed: () async {
            try {
              await appState.api.saveEmployeeSalaryStructure(userId, {
                'basicPay': basic.text.trim(), 'allowances': allowances.text.trim(),
                'deductions': deductions.text.trim(),
                'effectiveFrom': effective.toIso8601String().substring(0,10),
              });
              if (ctx.mounted) Navigator.pop(ctx);
              _message('Salary structure saved.');
              await _load();
            } catch (e) { setDialog(() => dialogError = e.toString()); }
          }, child: const Text('Save structure')),
        ],
      ),
    ));
    basic.dispose(); allowances.dispose(); deductions.dispose();
  }

  Future<void> _generatePayroll() async {
    if (appState.users.isEmpty) await appState.refreshUsersRemote();
    final employees = appState.users.where((u) => u.active && u.role != UserRole.client).toList();
    if (!mounted || employees.isEmpty) { _message('No active employees are available.'); return; }
    String userId = employees.first.id;
    final period = TextEditingController(text: DateTime.now().toString().substring(0,7));
    final remarks = TextEditingController();
    String? dialogError;
    await showDialog<void>(context: context, builder: (ctx) => StatefulBuilder(
      builder: (ctx, setDialog) => AlertDialog(
        title: const Text('Generate monthly payroll'),
        content: SizedBox(width: 420, child: Column(mainAxisSize: MainAxisSize.min, children: [
          DropdownButtonFormField<String>(value: userId, isExpanded: true,
            decoration: const InputDecoration(labelText: 'Employee'),
            items: employees.map((u) => DropdownMenuItem(value: u.id, child: Text(u.fullName))).toList(),
            onChanged: (v) => setDialog(() => userId = v ?? userId)),
          TextField(controller: period, decoration: const InputDecoration(labelText: 'Pay period (YYYY-MM)')),
          TextField(controller: remarks, decoration: const InputDecoration(labelText: 'Remarks')),
          const Align(alignment: Alignment.centerLeft,
            child: Text('Uses the saved salary structure and creates a draft for HR approval.')),
          if (dialogError != null) Text(dialogError!, style: const TextStyle(color: Colors.red)),
        ])),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(onPressed: () async {
            try {
              await appState.api.generateEmployeePayroll({
                'userId': userId, 'payPeriod': period.text.trim(), 'remarks': remarks.text.trim(),
              });
              if (ctx.mounted) Navigator.pop(ctx);
              _message('Payroll draft generated.');
              await _load();
            } catch (e) { setDialog(() => dialogError = e.toString()); }
          }, child: const Text('Generate draft')),
        ],
      ),
    ));
    period.dispose(); remarks.dispose();
  }

  Future<void> _showPayslip(Map<String,dynamic> payrollRow) async {
    try {
      final slip = await appState.api.getEmployeePayslip(payrollRow['id'] as int);
      if (!mounted) return;
      showDialog<void>(context: context, builder: (ctx) => AlertDialog(
        title: Text('Payslip • ${slip['payPeriod']}'),
        content: SizedBox(width: 420, child: SingleChildScrollView(child: Column(
          crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min,
          children: [
            Text('${slip['company']}', style: Theme.of(ctx).textTheme.titleMedium),
            Text('Employee: ${slip['employeeName']}'),
            Text('Employee ID: ${slip['employeeId']}'),
            const Divider(),
            _payslipLine('Basic pay', slip['basicPay']),
            _payslipLine('Allowances', slip['allowances']),
            _payslipLine('Gross pay', slip['grossPay']),
            _payslipLine('Deductions', slip['deductions']),
            const Divider(),
            _payslipLine('Net pay', slip['netPay'], strong: true),
            Text('Status: ${slip['status']}'),
            if (slip['paymentDate'].toString().isNotEmpty) Text('Payment date: ${slip['paymentDate']}'),
            if (slip['remarks'].toString().isNotEmpty) Text('Remarks: ${slip['remarks']}'),
          ],
        ))),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
          FilledButton.icon(
            onPressed: () => _downloadPayslip(slip),
            icon: const Icon(Icons.download_outlined),
            label: const Text('Download PDF'),
          ),
        ],
      ));
    } catch (e) { _message(e.toString()); }
  }

  Future<void> _downloadPayslip(Map<String, dynamic> slip) async {
    try {
      final document = pw.Document();
      final rows = <List<String>>[
        ['Basic pay', 'INR ${slip['basicPay']}'],
        ['Allowances', 'INR ${slip['allowances']}'],
        ['Gross pay', 'INR ${slip['grossPay']}'],
        ['Deductions', 'INR ${slip['deductions']}'],
        ['Net pay', 'INR ${slip['netPay']}'],
      ];
      document.addPage(pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(40),
        build: (context) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text('KNR DREAM HOMES',
                style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 6),
            pw.Text('EMPLOYEE PAYSLIP',
                style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold)),
            pw.Divider(),
            pw.Text('Pay period: ${slip['payPeriod']}'),
            pw.SizedBox(height: 8),
            pw.Text('Employee: ${slip['employeeName']}'),
            pw.Text('Employee ID: ${slip['employeeId']}'),
            pw.SizedBox(height: 18),
            pw.Table(
              border: pw.TableBorder.all(width: 0.5),
              columnWidths: {
                0: const pw.FlexColumnWidth(2),
                1: const pw.FlexColumnWidth(1),
              },
              children: [
                pw.TableRow(
                  decoration: const pw.BoxDecoration(color: PdfColors.grey300),
                  children: [
                    pw.Padding(padding: const pw.EdgeInsets.all(8), child: pw.Text('Description')),
                    pw.Padding(padding: const pw.EdgeInsets.all(8), child: pw.Text('Amount')),
                  ],
                ),
                ...rows.map((row) => pw.TableRow(children: [
                  pw.Padding(padding: const pw.EdgeInsets.all(8), child: pw.Text(row[0])),
                  pw.Padding(padding: const pw.EdgeInsets.all(8), child: pw.Text(row[1])),
                ])),
              ],
            ),
            pw.SizedBox(height: 16),
            pw.Text('Payment status: ${slip['status']}'),
            if (slip['paymentDate'].toString().isNotEmpty)
              pw.Text('Payment date: ${slip['paymentDate']}'),
            if (slip['remarks'].toString().isNotEmpty)
              pw.Text('Remarks: ${slip['remarks']}'),
            pw.Spacer(),
            pw.Divider(),
            pw.Text('This is a computer-generated payslip.',
                style: const pw.TextStyle(fontSize: 9)),
          ],
        ),
      ));
      final bytes = await document.save();
      final period = slip['payPeriod'].toString().replaceAll('-', '_');
      final saved = await FilePicker.platform.saveFile(
        fileName: 'KNR_Payslip_$period.pdf',
        bytes: bytes,
      );
      if (saved != null) _message('Payslip PDF saved.');
    } catch (e) {
      _message('Could not create payslip PDF: $e');
    }
  }

  Widget _payslipLine(String label, dynamic amount, {bool strong = false}) =>
      Padding(padding: const EdgeInsets.symmetric(vertical: 4), child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [Text(label, style: TextStyle(fontWeight: strong ? FontWeight.bold : FontWeight.normal)),
          Text('₹$amount', style: TextStyle(fontWeight: strong ? FontWeight.bold : FontWeight.normal))],
      ));

  Future<void> _addPayroll() async {
    if (appState.users.isEmpty) await appState.refreshUsersRemote();
    final employees = appState.users.where((u) => u.active && u.role != UserRole.client).toList();
    if (!mounted || employees.isEmpty) { _message('No active employees are available.'); return; }
    String userId = employees.first.id;
    final periodCtrl = TextEditingController(text: DateTime.now().toString().substring(0,7));
    final basicCtrl = TextEditingController();
    final allowanceCtrl = TextEditingController(text: '0');
    final deductionCtrl = TextEditingController(text: '0');
    final remarksCtrl = TextEditingController();
    String? dialogError;
    await showDialog<void>(context: context, builder: (ctx) => StatefulBuilder(
      builder: (ctx, setDialog) => AlertDialog(
        title: const Text('Create payroll record'),
        content: SizedBox(width: 440, child: SingleChildScrollView(child: Column(
          mainAxisSize: MainAxisSize.min, children: [
            DropdownButtonFormField<String>(value: userId, isExpanded: true,
              decoration: const InputDecoration(labelText: 'Employee'),
              items: employees.map((u) => DropdownMenuItem(value: u.id, child: Text(u.fullName))).toList(),
              onChanged: (v) => setDialog(() => userId = v ?? userId)),
            TextField(controller: periodCtrl, decoration: const InputDecoration(labelText: 'Pay period (YYYY-MM)')),
            TextField(controller: basicCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Basic pay')),
            TextField(controller: allowanceCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Allowances')),
            TextField(controller: deductionCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Deductions')),
            TextField(controller: remarksCtrl, decoration: const InputDecoration(labelText: 'Remarks')),
            if (dialogError != null) Text(dialogError!, style: const TextStyle(color: Colors.red)),
          ],
        ))),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(onPressed: () async {
            try {
              await appState.api.createEmployeePayroll({
                'userId': userId, 'payPeriod': periodCtrl.text.trim(),
                'basicPay': basicCtrl.text.trim(), 'allowances': allowanceCtrl.text.trim(),
                'deductions': deductionCtrl.text.trim(), 'remarks': remarksCtrl.text.trim(),
              });
              if (ctx.mounted) Navigator.pop(ctx);
              await _load();
            } catch (e) { setDialog(() => dialogError = e.toString()); }
          }, child: const Text('Save draft')),
        ],
      ),
    ));
    periodCtrl.dispose(); basicCtrl.dispose(); allowanceCtrl.dispose(); deductionCtrl.dispose(); remarksCtrl.dispose();
  }

  Future<void> _uploadDocument() async {
    if (appState.users.isEmpty) await appState.refreshUsersRemote();
    final employees = appState.users.where((u) => u.active && u.role != UserRole.client).toList();
    if (!mounted || employees.isEmpty) { _message('No active employees are available.'); return; }
    String userId = employees.first.id;
    String type = 'Identity Proof';
    DateTime? expiryDate;
    final result = await showDialog<Map<String, String>>(context: context, builder: (ctx) {
      return StatefulBuilder(builder: (ctx, setDialog) => AlertDialog(
        title: const Text('Upload employee document'),
        content: SizedBox(width: 420, child: Column(mainAxisSize: MainAxisSize.min, children: [
          DropdownButtonFormField<String>(value: userId, isExpanded: true,
            decoration: const InputDecoration(labelText: 'Employee'),
            items: employees.map((u) => DropdownMenuItem(value: u.id, child: Text(u.fullName))).toList(),
            onChanged: (v) => setDialog(() => userId = v ?? userId)),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(expiryDate == null ? 'Expiry date: Not set' : 'Expiry date: ${expiryDate!.toIso8601String().substring(0,10)}'),
            trailing: const Icon(Icons.event),
            onTap: () async {
              final picked = await showDatePicker(
                context: ctx,
                initialDate: expiryDate ?? DateTime.now().add(const Duration(days: 365)),
                firstDate: DateTime.now(),
                lastDate: DateTime(2100),
              );
              if (picked != null) setDialog(() => expiryDate = picked);
            },
          ),
          DropdownButtonFormField<String>(value: type,
            decoration: const InputDecoration(labelText: 'Document type'),
            items: const ['Identity Proof','Address Proof','Education Certificate','Employment Contract','Other']
              .map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
            onChanged: (v) => setDialog(() => type = v ?? type)),
        ])),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, {'userId':userId,'type':type,'expiryDate':expiryDate?.toIso8601String().substring(0,10) ?? ''}), child: const Text('Choose file')),
        ],
      ));
    });
    if (result == null) return;
    final picked = await FilePicker.platform.pickFiles(type: FileType.custom,
      allowedExtensions: const ['pdf','png','jpg','jpeg','docx','xlsx'], withData: true);
    if (picked == null || picked.files.single.bytes == null) return;
    try {
      final uploaded = await appState.api.uploadEmployeeDocument(bytes: picked.files.single.bytes!,
        fileName: picked.files.single.name, documentType: result['type']!, userId: result['userId']);
      if (result['expiryDate']?.isNotEmpty == true) {
        await appState.api.updateEmployeeDocumentExpiry(uploaded['id'] as int, DateTime.parse(result['expiryDate']!));
      }
      _message('Document uploaded for review.');
      await _load();
    } catch (e) { _message(e.toString()); }
  }

  Future<void> _downloadDocument(Map<String,dynamic> d) async {
    try {
      final bytes = await appState.api.downloadEmployeeDocument(d['id'] as int);
      await FilePicker.platform.saveFile(fileName: d['fileName']?.toString() ?? 'employee-document',
          bytes: bytes);
    } catch (e) { _message(e.toString()); }
  }

  Future<void> _setDocumentExpiry(Map<String,dynamic> d) async {
    final current = d['expiryDate'] == null ? null : DateTime.tryParse(d['expiryDate'].toString());
    final picked = await showDatePicker(
      context: context,
      initialDate: current ?? DateTime.now().add(const Duration(days: 365)),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked == null) return;
    try {
      await appState.api.updateEmployeeDocumentExpiry(d['id'] as int, picked);
      _message('Document expiry date updated.');
      await _load();
    } catch (e) { _message(e.toString()); }
  }

  Future<void> _reviewDocument(Map<String,dynamic> d, String status) async {
    try {
      await appState.api.reviewEmployeeDocument(d['id'] as int, status, '');
      await _load();
    } catch (e) { _message(e.toString()); }
  }

  Future<void> _payrollAction(Map<String,dynamic> p, String status) async {
    try {
      await appState.api.updateEmployeePayrollStatus(p['id'] as int, status);
      await _load();
    } catch (e) { _message(e.toString()); }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('HR Operations'), actions: [
      IconButton(onPressed: loading ? null : _load, icon: const Icon(Icons.refresh)),
    ], bottom: TabBar(controller: tabs, tabs: const [
      Tab(text: 'Shifts', icon: Icon(Icons.schedule)),
      Tab(text: 'Payroll', icon: Icon(Icons.payments_outlined)),
      Tab(text: 'Documents', icon: Icon(Icons.folder_outlined)),
    ])),
    floatingActionButton: AnimatedBuilder(animation: tabs, builder: (_,__) =>
      (canManage || tabs.index == 2) ? FloatingActionButton.extended(
        onPressed: tabs.index == 0 ? _addShift : tabs.index == 1 ? _addPayroll : _uploadDocument,
        icon: const Icon(Icons.add),
        label: Text(tabs.index == 0 ? 'Assign shift' : tabs.index == 1 ? 'Create payroll' : 'Upload document'),
      ) : const SizedBox.shrink()),
    body: loading && shifts.isEmpty && payroll.isEmpty && documents.isEmpty
      ? const Center(child: CircularProgressIndicator())
      : error != null ? Center(child: Padding(padding: const EdgeInsets.all(24), child: Text(error!)))
      : TabBarView(controller: tabs, children: [
        _shiftList(), _payrollList(), _documentList(),
      ]),
  );

  Widget _shiftList() => RefreshIndicator(onRefresh: _load, child: ListView(
    padding: const EdgeInsets.all(12), children: [
      Text('Schedule window: ${from.toString().substring(0,10)} to ${to.toString().substring(0,10)}',
        style: Theme.of(context).textTheme.bodySmall),
      if (shifts.isEmpty) const ListTile(title: Text('No shifts scheduled in this period.')),
      ...shifts.map((s) => Card(child: ListTile(
        leading: const CircleAvatar(child: Icon(Icons.access_time)),
        title: Text('${s['employeeName']} • ${s['shiftName']}'),
        subtitle: Text('${s['shiftDate']}  |  ${s['startTime']} – ${s['endTime']}\nBreak: ${s['breakMinutes']} minutes'),
        isThreeLine: true,
        trailing: canManage ? IconButton(icon: const Icon(Icons.delete_outline),
          onPressed: () async { try { await appState.api.deleteHrShift(s['id'] as int); await _load(); } catch(e){_message(e.toString());} }) : null,
      ))),
    ],
  ));

  Widget _payrollList() => RefreshIndicator(onRefresh: _load, child: ListView(
    padding: const EdgeInsets.all(12), children: [
      if (canManage) Wrap(spacing: 8, runSpacing: 8, children: [
        OutlinedButton.icon(onPressed: _configureSalaryStructure,
          icon: const Icon(Icons.account_balance_wallet_outlined), label: const Text('Salary structures')),
        FilledButton.tonalIcon(onPressed: _generatePayroll,
          icon: const Icon(Icons.auto_awesome), label: const Text('Generate payroll')),
      ]),
      if (payroll.isEmpty) const ListTile(title: Text('No payroll records available.')),
      ...payroll.map((p) => Card(child: ListTile(
        leading: const CircleAvatar(child: Icon(Icons.receipt_long)),
        title: Text('${p['employeeName']} • ${p['payPeriod']}'),
        subtitle: Text('Net pay: ₹${p['netPay']}  |  Status: ${p['status']}\nBasic: ₹${p['basicPay']}  •  Allowances: ₹${p['allowances']}  •  Deductions: ₹${p['deductions']}'),
        isThreeLine: true,
        trailing: Wrap(mainAxisSize: MainAxisSize.min, children: [
          IconButton(tooltip: 'View payslip', icon: const Icon(Icons.receipt_long_outlined),
            onPressed: () => _showPayslip(p)),
          if (canManage && p['status'] == 'DRAFT')
            IconButton(tooltip: 'Approve', icon: const Icon(Icons.check_circle_outline),
              onPressed: () => _payrollAction(p,'APPROVED')),
          if (canManage && p['status'] == 'APPROVED')
            IconButton(tooltip: 'Mark paid', icon: const Icon(Icons.paid_outlined),
              onPressed: () => _payrollAction(p,'PAID')),
        ]),
      ))),
    ],
  ));

  Widget _documentList() => RefreshIndicator(onRefresh: _load, child: ListView(
    padding: const EdgeInsets.all(12), children: [
      if (canManage) Card(child: Padding(
        padding: const EdgeInsets.all(12),
        child: Wrap(spacing: 14, runSpacing: 8, children: [
          Text('Expired: ${documents.where((d) => d['expiryStatus'] == 'EXPIRED').length}',
              style: const TextStyle(fontWeight: FontWeight.w700)),
          Text('Expiring in 30 days: ${documents.where((d) => d['expiryStatus'] == 'EXPIRING_SOON').length}',
              style: const TextStyle(fontWeight: FontWeight.w700)),
          Text('Expiry not set: ${documents.where((d) => d['expiryStatus'] == 'NOT_SET').length}',
              style: const TextStyle(fontWeight: FontWeight.w700)),
        ]),
      )),
      if (documents.isEmpty) const ListTile(title: Text('No employee documents uploaded.')),
      ...documents.map((d) => Card(child: ListTile(
        leading: const CircleAvatar(child: Icon(Icons.description_outlined)),
        title: Text('${d['employeeName']} • ${d['documentType']}'),
        subtitle: Text('${d['fileName']}  |  ${d['status']}\nExpiry: ${d['expiryDate'] ?? 'Not recorded'} • ${d['expiryStatus'] ?? 'NOT_SET'}'),
        trailing: Wrap(children: [
          if (canManage)
            IconButton(tooltip: 'Set expiry date', icon: const Icon(Icons.event_available_outlined),
              onPressed: () => _setDocumentExpiry(d)),
          IconButton(tooltip: 'Download', icon: const Icon(Icons.download_outlined),
            onPressed: () => _downloadDocument(d)),
          if (canManage && d['status'] == 'PENDING')
            PopupMenuButton<String>(onSelected: (v) => _reviewDocument(d,v),
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'VERIFIED', child: Text('Verify')),
                PopupMenuItem(value: 'REJECTED', child: Text('Reject')),
              ]),
        ]),
      ))),
    ],
  ));
}
