import 'package:flutter/material.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../data/app_state.dart';
import '../widgets/common.dart';

class ProjectManagerLogsScreen extends StatelessWidget {
  const ProjectManagerLogsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final logs = appState.pmManagedLogs;

        return Scaffold(
          backgroundColor: Colors.white,
          appBar: const KnrHeader(
            title: 'Project Manager • Logs',
            showBack: true,
          ),
          body: logs.isEmpty
              ? const Center(
                  child: Text(
                    'No employee logs recorded yet.',
                    style: TextStyle(color: Colors.black54),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: logs.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (_, i) {
                    final log = logs[i];
                    return ListTile(
                      leading: const Icon(
                        Icons.history,
                        color: KnrColors.primary,
                      ),
                      title: Text(
                        '${log.action.name.toUpperCase()} — ${log.detail}',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        '${log.actorName} (${log.userId})\n${dmy(log.timestamp)}',
                        style: const TextStyle(fontSize: 11),
                      ),
                      isThreeLine: true,
                    );
                  },
                ),
        );
      },
    );
  }
}
