import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../data/app_state.dart';
import '../widgets/common.dart';

class ProjectManagerProjectUpdatesScreen extends StatelessWidget {
  const ProjectManagerProjectUpdatesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final user = appState.currentUser;
        final updates = user == null
            ? const []
            : appState.projectUpdatesForUser(user.id);

        return Scaffold(
          backgroundColor: Colors.white,
          appBar: const KnrHeader(
            title: 'Project Manager • Project Updates',
            showBack: true,
          ),
          body: updates.isEmpty
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text(
                      'There is no projects assigned for this user, contact the project manager',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: Colors.black54,
                      ),
                    ),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: updates.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (_, i) {
                    final item = updates[i];
                    return ListTile(
                      leading: const Icon(
                        Icons.track_changes,
                        color: KnrColors.primary,
                      ),
                      title: Text(
                        '${item.projectId} — ${item.title}',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(item.update),
                    );
                  },
                ),
        );
      },
    );
  }
}