import 'package:flutter/material.dart';

import '../../data/app_state.dart';
import '../widgets/common.dart';

class ClientProjectMessagesScreen extends StatefulWidget {
  const ClientProjectMessagesScreen({super.key, required this.project});
  final Map<String, dynamic> project;

  @override
  State<ClientProjectMessagesScreen> createState() =>
      _ClientProjectMessagesScreenState();
}

class _ClientProjectMessagesScreenState
    extends State<ClientProjectMessagesScreen> {
  final TextEditingController composer = TextEditingController();
  final ScrollController scroll = ScrollController();
  bool loading = true;
  bool sending = false;
  String? error;
  List<Map<String, dynamic>> messages = [];

  String get projectId => widget.project['id'].toString();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    composer.dispose();
    scroll.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final rows = await appState.api.listProjectMessages(projectId);
      if (!mounted) return;
      setState(() {
        messages = rows;
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        error = e.toString();
        loading = false;
      });
    }
  }

  Future<void> _send() async {
    final value = composer.text.trim();
    if (value.isEmpty || sending) return;
    setState(() => sending = true);
    try {
      await appState.api.sendProjectMessage(projectId, value);
      composer.clear();
      await _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Message could not be sent: $e')),
      );
    } finally {
      if (mounted) setState(() => sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: KnrHeader(
        title: 'Project Messages',
        showBack: true,
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            color: Theme.of(context).colorScheme.surfaceContainerHighest,
            child: Text(widget.project['name']?.toString() ?? 'Project',
                style: Theme.of(context).textTheme.titleMedium),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                controller: scroll,
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(12),
                children: [
                  if (loading) const LinearProgressIndicator(),
                  if (error != null)
                    ListTile(
                      title: Text(error!),
                      trailing: TextButton(
                        onPressed: _load,
                        child: const Text('Retry'),
                      ),
                    ),
                  if (!loading && error == null && messages.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                          'No messages yet. Start the project conversation below.'),
                    ),
                  for (final item in messages)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    item['senderName']?.toString() ??
                                        'Project member',
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w600),
                                  ),
                                ),
                                Text(
                                  item['senderRole']?.toString() ?? '',
                                  style: Theme.of(context).textTheme.labelSmall,
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(item['message']?.toString() ?? ''),
                            const SizedBox(height: 6),
                            Align(
                              alignment: Alignment.centerRight,
                              child: Text(
                                item['createdAt']?.toString() ?? '',
                                style: Theme.of(context).textTheme.labelSmall,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: TextField(
                      controller: composer,
                      minLines: 1,
                      maxLines: 4,
                      maxLength: 4000,
                      decoration: const InputDecoration(
                        hintText: 'Write a project message...',
                        border: OutlineInputBorder(),
                        counterText: '',
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    tooltip: 'Send message',
                    onPressed: sending ? null : _send,
                    icon: sending
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.send),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
