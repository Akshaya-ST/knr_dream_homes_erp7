import 'package:flutter/material.dart';
import '../../data/app_state.dart';

class AttendanceRegularizationScreen extends StatefulWidget {
  const AttendanceRegularizationScreen({super.key});

  @override
  State<AttendanceRegularizationScreen> createState() => _AttendanceRegularizationScreenState();
}

class _AttendanceRegularizationScreenState extends State<AttendanceRegularizationScreen> {
  DateTime selectedDate = DateTime.now();
  TimeOfDay? checkIn;
  TimeOfDay? checkOut;
  final reason = TextEditingController();
  bool loading = false;
  bool submitting = false;
  String? error;
  List<Map<String, dynamic>> requests = [];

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

  String _date(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  String _time(TimeOfDay? t) => t == null
      ? 'Not provided'
      : '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  String? _timestamp(TimeOfDay? t) => t == null
      ? null
      : '${_date(selectedDate)}T${_time(t)}:00';

  Future<void> _load() async {
    setState(() { loading = true; error = null; });
    try {
      final rows = await appState.api.listAttendanceRegularizationRequests();
      if (!mounted) return;
      setState(() { requests = rows; loading = false; });
    } catch (e) {
      if (!mounted) return;
      setState(() { error = e.toString(); loading = false; });
    }
  }

  Future<void> _chooseDate() async {
    final picked = await showDatePicker(
      context: context, initialDate: selectedDate,
      firstDate: DateTime(2020), lastDate: DateTime.now(),
    );
    if (picked != null) setState(() {
      selectedDate = picked;
      checkIn = null;
      checkOut = null;
    });
  }

  Future<void> _chooseTime(bool isCheckIn) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: isCheckIn
          ? (checkIn ?? const TimeOfDay(hour: 9, minute: 0))
          : (checkOut ?? const TimeOfDay(hour: 18, minute: 0)),
    );
    if (picked != null) setState(() {
      if (isCheckIn) { checkIn = picked; } else { checkOut = picked; }
    });
  }

  Future<void> _submit() async {
    if (checkIn == null && checkOut == null) {
      setState(() => error = 'Provide at least one corrected time.');
      return;
    }
    if (reason.text.trim().isEmpty) {
      setState(() => error = 'Explain why the attendance needs correction.');
      return;
    }
    if (checkIn != null && checkOut != null &&
        (checkOut!.hour * 60 + checkOut!.minute) < (checkIn!.hour * 60 + checkIn!.minute)) {
      setState(() => error = 'Check-out must be later than check-in.');
      return;
    }
    setState(() { submitting = true; error = null; });
    try {
      await appState.api.submitAttendanceRegularization({
        'attendanceDate': _date(selectedDate),
        'requestedCheckIn': _timestamp(checkIn),
        'requestedCheckOut': _timestamp(checkOut),
        'reason': reason.text.trim(),
      });
      reason.clear();
      if (!mounted) return;
      setState(() { submitting = false; checkIn = null; checkOut = null; });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Attendance correction sent to HR.')),
      );
      await _load();
    } catch (e) {
      if (!mounted) return;
      setState(() { submitting = false; error = e.toString(); });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Attendance Correction Requests')),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            Text('Request an attendance correction',
                style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: submitting ? null : _chooseDate,
              icon: const Icon(Icons.calendar_today),
              label: Text('Attendance date: ${_date(selectedDate)}'),
            ),
            const SizedBox(height: 8),
            Wrap(spacing: 8, runSpacing: 8, children: [
              OutlinedButton.icon(
                onPressed: submitting ? null : () => _chooseTime(true),
                icon: const Icon(Icons.login),
                label: Text('Check-in: ${_time(checkIn)}'),
              ),
              OutlinedButton.icon(
                onPressed: submitting ? null : () => _chooseTime(false),
                icon: const Icon(Icons.logout),
                label: Text('Check-out: ${_time(checkOut)}'),
              ),
            ]),
            const SizedBox(height: 10),
            TextField(
              controller: reason, minLines: 2, maxLines: 4,
              decoration: const InputDecoration(
                labelText: 'Reason for correction',
                hintText: 'Explain the missed or incorrect attendance entry',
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
                  ? const SizedBox(width: 16, height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.send),
              label: Text(submitting ? 'Submitting...' : 'Submit request'),
            ),
            const Divider(height: 32),
            Text('My correction history',
                style: Theme.of(context).textTheme.titleLarge),
            if (loading) const LinearProgressIndicator(),
            if (error != null && requests.isEmpty)
              ListTile(title: Text(error!), trailing:
                TextButton(onPressed: _load, child: const Text('Retry'))),
            if (!loading && requests.isEmpty && error == null)
              const Padding(
                padding: EdgeInsets.all(16),
                child: Text('No attendance correction requests yet.'),
              ),
            for (final item in requests)
              Card(child: ListTile(
                leading: const Icon(Icons.fact_check_outlined),
                title: Text('${item['attendanceDate'] ?? ''} • ${item['status'] ?? 'PENDING'}'),
                subtitle: Text(
                  'Check-in: ${item['requestedCheckIn'] ?? 'Unchanged'}\n'
                  'Check-out: ${item['requestedCheckOut'] ?? 'Unchanged'}\n'
                  '${item['reason'] ?? ''}'
                  '${(item['reviewerRemarks'] ?? '').toString().isEmpty ? '' : '\nHR: ${item['reviewerRemarks']}'}',
                ),
                isThreeLine: true,
              )),
          ],
        ),
      ),
    );
  }
}
