import 'package:flutter/material.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../data/app_state.dart';
import '../widgets/common.dart';

class AuditTrailScreen extends StatelessWidget {
  const AuditTrailScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final logs = appState.myAuditLogs;
        return Scaffold(
          backgroundColor: Colors.white,
          appBar: const KnrHeader(title: 'My Audit Trail', showBack: true),
          body: logs.isEmpty
              ? const Center(
                  child: Text('No audit logs for this account.',
                      style: TextStyle(color: Colors.black54)),
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: logs.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (_, i) {
                    final l = logs[i];
                    return ListTile(
                      leading:
                          const Icon(Icons.history, color: KnrColors.primary),
                      title: Text(
                        '${l.action.name.toUpperCase()} — ${l.detail}',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        '${l.actorName} (${l.userId}) • ${dmy(l.timestamp)}',
                        style: const TextStyle(fontSize: 11),
                      ),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete_outline,
                            color: KnrColors.red),
                        tooltip: 'Delete log',
                        onPressed: () {
                          // TODO(backend): DELETE /audit-logs/{id}
                          appState.deleteAuditLog(l.id);
                        },
                      ),
                    );
                  },
                ),
        );
      },
    );
  }
}
