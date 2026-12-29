import 'package:flutter/material.dart';
import '../../data/app_state.dart';
import '../../data/api_client.dart';

class TaskDependenciesDialog extends StatefulWidget {
  const TaskDependenciesDialog({super.key, required this.task, this.managerView = false});
  final Map<String, dynamic> task;
  final bool managerView;
  @override
  State<TaskDependenciesDialog> createState() => _TaskDependenciesDialogState();
}

class _TaskDependenciesDialogState extends State<TaskDependenciesDialog> {
  bool _loading = true, _saving = false;
  String? _error;
  List<Map<String, dynamic>> _items = [], _tasks = [];
  int? _selected;
  int get _taskId => int.tryParse(widget.task['id']?.toString() ?? '') ?? 0;
  String get _projectId => widget.task['projectId']?.toString() ?? '';

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final result = await appState.api.listTaskDependencies(_taskId);
      _items = (result['items'] as List? ?? []).whereType<Map<String,dynamic>>().toList();
      if (widget.managerView) {
        final all = await appState.api.listTasks();
        _tasks = all.where((t) => t['projectId']?.toString() == _projectId &&
          int.tryParse(t['id']?.toString() ?? '') != _taskId &&
          !_items.any((d) => d['dependsOnTaskId'].toString() == t['id'].toString()))
          .toList();
      }
    } on ApiException catch (e) { _error = e.message; }
    catch (_) { _error = 'Unable to load task dependencies.'; }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _add() async {
    if (_selected == null) return;
    setState(() => _saving = true);
    try { await appState.api.addTaskDependency(_taskId, _selected!); _selected = null; await _load(); }
    on ApiException catch (e) { if (mounted) setState(() => _error = e.message); }
    catch (_) { if (mounted) setState(() => _error = 'Unable to add dependency.'); }
    if (mounted) setState(() => _saving = false);
  }

  Future<void> _remove(int id) async {
    setState(() => _saving = true);
    try { await appState.api.removeTaskDependency(_taskId, id); await _load(); }
    on ApiException catch (e) { if (mounted) setState(() => _error = e.message); }
    catch (_) { if (mounted) setState(() => _error = 'Unable to remove dependency.'); }
    if (mounted) setState(() => _saving = false);
  }

  @override
  Widget build(BuildContext context) {
    final blocked = _items.any((d) => d['blocked'] == true);
    return AlertDialog(
      title: const Text('Task dependencies'),
      content: SizedBox(width: 460, child: _loading
        ? const Center(child: CircularProgressIndicator())
        : SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (_error != null) Padding(padding: const EdgeInsets.only(bottom: 10), child: Text(_error!, style: const TextStyle(color: Colors.red))),
          if (_items.isEmpty) const Text('No prerequisite tasks are linked.'),
          if (blocked) const ListTile(contentPadding: EdgeInsets.zero, leading: Icon(Icons.lock_outline, color: Colors.deepOrange), title: Text('This task is blocked'), subtitle: Text('Complete and approve the prerequisite tasks first.')),
          ..._items.map((d) => ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(d['blocked'] == true ? Icons.lock_outline : Icons.check_circle_outline, color: d['blocked'] == true ? Colors.deepOrange : Colors.green),
            title: Text(d['dependsOnTitle']?.toString() ?? 'Prerequisite task'),
            subtitle: Text(d['blocked'] == true ? 'Waiting for approval' : 'Approved and complete'),
            trailing: widget.managerView ? IconButton(tooltip: 'Remove dependency', onPressed: _saving ? null : () => _remove(int.parse(d['id'].toString())), icon: const Icon(Icons.delete_outline)) : null,
          )),
          if (widget.managerView) ...[
            const Divider(),
            const Text('Add prerequisite task', style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            DropdownButtonFormField<int>(
              value: _selected,
              isExpanded: true,
              decoration: const InputDecoration(border: OutlineInputBorder(), labelText: 'Select task in this project'),
              items: _tasks.map((t) => DropdownMenuItem<int>(value: int.tryParse(t['id'].toString()), child: Text(t['title']?.toString() ?? 'Task', overflow: TextOverflow.ellipsis))).toList(),
              onChanged: _saving ? null : (v) => setState(() => _selected = v),
            ),
            const SizedBox(height: 8),
            Align(alignment: Alignment.centerRight, child: FilledButton.icon(onPressed: _saving || _selected == null ? null : _add, icon: const Icon(Icons.add), label: const Text('ADD DEPENDENCY'))),
          ],
        ]))),
      actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('CLOSE'))],
    );
  }
}
