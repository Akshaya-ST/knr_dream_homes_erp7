import 'package:flutter/material.dart';

import '../../data/api_client.dart';
import '../../data/app_state.dart';

class TaskProgressDialog extends StatefulWidget {
  const TaskProgressDialog({
    super.key,
    required this.task,
    required this.allowUpdate,
  });

  final Map<String, dynamic> task;
  final bool allowUpdate;

  @override
  State<TaskProgressDialog> createState() => _TaskProgressDialogState();
}

class _TaskProgressDialogState extends State<TaskProgressDialog> {
  final TextEditingController _noteController = TextEditingController();
  List<Map<String, dynamic>> _updates = [];
  bool _loading = true;
  bool _saving = false;
  late double _progress;

  int get _taskId => int.tryParse(widget.task['id']?.toString() ?? '') ?? -1;

  @override
  void initState() {
    super.initState();
    _progress = ((widget.task['progressPercent'] as num?)?.toDouble() ?? 0)
        .clamp(0, 99)
        .toDouble();
    _load();
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final rows = await appState.api.listTaskProgress(_taskId);
      if (mounted) {
        setState(() {
          _updates = rows;
          _loading = false;
        });
      }
    } on ApiException catch (e) {
      if (mounted) {
        setState(() => _loading = false);
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _save() async {
    if (_taskId < 0) return;
    setState(() => _saving = true);
    try {
      await appState.api.updateTaskProgress(
          _taskId, _progress.round(), _noteController.text.trim());
      if (!mounted) return;
      Navigator.pop(context, true);
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Unable to save task progress.')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  String _dateLabel(dynamic value) {
    final date = DateTime.tryParse(value?.toString() ?? '')?.toLocal();
    if (date == null) return '';
    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year} ${date.hour.toString().padLeft(2, '0')}:'
        '${date.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final current = ((widget.task['progressPercent'] as num?)?.toInt() ?? 0);
    return AlertDialog(
      title: Text('Task progress • ${widget.task['title'] ?? 'Task'}'),
      content: SizedBox(
        width: 520,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Current progress: $current%'),
              const SizedBox(height: 8),
              LinearProgressIndicator(value: current / 100, minHeight: 8),
              if (widget.allowUpdate) ...[
                const SizedBox(height: 20),
                Text('New progress: ${_progress.round()}%'),
                Slider(
                  value: _progress,
                  min: 0,
                  max: 99,
                  divisions: 99,
                  label: '${_progress.round()}%',
                  onChanged: _saving
                      ? null
                      : (value) => setState(() => _progress = value),
                ),
                TextField(
                  controller: _noteController,
                  maxLength: 500,
                  minLines: 2,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Progress update note (optional)',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
              const Divider(height: 28),
              const Text('PROGRESS HISTORY',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              if (_loading) const Center(child: CircularProgressIndicator()),
              if (!_loading && _updates.isEmpty)
                const Text('No progress updates have been recorded yet.'),
              ..._updates.map((item) => ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: CircleAvatar(
                      radius: 17,
                      child: Text('${item['progressPercent'] ?? 0}%',
                          style: const TextStyle(fontSize: 10)),
                    ),
                    title: Text((item['note']?.toString() ?? '').isEmpty
                        ? 'Progress updated'
                        : item['note'].toString()),
                    subtitle: Text(
                        '${item['authorId'] ?? 'Employee'} • ${_dateLabel(item['createdAt'])}'),
                  )),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
            onPressed: _saving ? null : () => Navigator.pop(context, false),
            child: const Text('CLOSE')),
        if (widget.allowUpdate)
          FilledButton(
            onPressed: _saving ? null : _save,
            child: _saving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2))
                : const Text('SAVE PROGRESS'),
          ),
      ],
    );
  }
}
