import 'package:flutter/material.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../data/app_state.dart';
import '../../models/models.dart';
import '../widgets/common.dart';

class MdAllAuditScreen extends StatelessWidget {
  const MdAllAuditScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final logs = appState.allAuditLogs;

        return Scaffold(
          backgroundColor: Colors.white,
          appBar: const KnrHeader(
            title: 'MD • All Employees Audit Logs',
            showBack: true,
          ),
          body: logs.isEmpty
              ? const Center(
                  child: Text(
                    'No audit logs recorded yet.',
                    style: TextStyle(color: Colors.black54),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: logs.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (_, i) {
                    final log = logs[i];
                    final user = appState.users.firstWhere(
                      (u) => u.id == log.userId,
                      orElse: () => AppUser(
                        id: log.userId,
                        employeeCode: '—',
                        fullName: log.actorName,
                        email: '',
                        mobile: '',
                        department: '',
                        designation: '',
                        username: '',
                        role: UserRole.employee,
                        password: '',
                      ),
                    );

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
                        '${log.actorName} (${user.role.label} • ${user.employeeCode})\n'
                        '${dmy(log.timestamp)} • ID: ${log.id}',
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
