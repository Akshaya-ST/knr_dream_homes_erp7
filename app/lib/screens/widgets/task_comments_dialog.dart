import 'package:flutter/material.dart';

import '../../data/api_client.dart';
import '../../data/app_state.dart';

class TaskCommentsDialog extends StatefulWidget {
  const TaskCommentsDialog({super.key, required this.task});

  final Map<String, dynamic> task;

  @override
  State<TaskCommentsDialog> createState() => _TaskCommentsDialogState();
}

class _TaskCommentsDialogState extends State<TaskCommentsDialog> {
  final TextEditingController _messageController = TextEditingController();
  List<Map<String, dynamic>> _comments = [];
  bool _loading = true;
  bool _sending = false;
  String? _error;

  int get _taskId => int.tryParse(widget.task['id']?.toString() ?? '') ?? -1;

  @override
  void initState() {
    super.initState();
    _loadComments();
  }

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _loadComments() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final rows = await appState.api.listTaskComments(_taskId);
      if (!mounted) return;
      setState(() => _comments = rows);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Unable to load task comments.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _postComment() async {
    final message = _messageController.text.trim();
    if (message.isEmpty || _sending) return;
    setState(() => _sending = true);
    try {
      await appState.api.postTaskComment(_taskId, message);
      _messageController.clear();
      await _loadComments();
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Unable to post the comment.')),
        );
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  String _dateLabel(dynamic value) {
    final date = DateTime.tryParse(value?.toString() ?? '');
    if (date == null) return '';
    final local = date.toLocal();
    return '${local.day.toString().padLeft(2, '0')}/'
        '${local.month.toString().padLeft(2, '0')}/'
        '${local.year} ${local.hour.toString().padLeft(2, '0')}:'
        '${local.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Task discussion • ${widget.task['title'] ?? 'Task'}'),
      content: SizedBox(
        width: 560,
        height: 440,
        child: Column(
          children: [
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _error != null
                      ? Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(_error!, textAlign: TextAlign.center),
                              const SizedBox(height: 8),
                              TextButton(onPressed: _loadComments, child: const Text('RETRY')),
                            ],
                          ),
                        )
                      : _comments.isEmpty
                          ? const Center(child: Text('No comments yet. Start the discussion.'))
                          : ListView.separated(
                              itemCount: _comments.length,
                              separatorBuilder: (_, __) => const Divider(height: 16),
                              itemBuilder: (context, index) {
                                final comment = _comments[index];
                                return Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            comment['authorName']?.toString() ?? 'User',
                                            style: const TextStyle(fontWeight: FontWeight.w700),
                                          ),
                                        ),
                                        Text(
                                          _dateLabel(comment['createdAt']),
                                          style: Theme.of(context).textTheme.bodySmall,
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 5),
                                    Text(comment['message']?.toString() ?? ''),
                                  ],
                                );
                              },
                            ),
            ),
            const Divider(),
            TextField(
              controller: _messageController,
              minLines: 2,
              maxLines: 4,
              maxLength: 4000,
              decoration: const InputDecoration(
                hintText: 'Write a task comment...',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('CLOSE')),
        FilledButton.icon(
          onPressed: _sending ? null : _postComment,
          icon: _sending
              ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
              : const Icon(Icons.send),
          label: const Text('POST COMMENT'),
        ),
      ],
    );
  }
}
