import 'package:flutter/material.dart';

import '../../data/app_state.dart';
import '../../models/models.dart';
import '../widgets/common.dart';
import '../erp_operations_hub.dart';
import 'trainee_active_employees_screen.dart';
import 'trainee_notifications_screen.dart';
import 'trainee_profile_screen.dart';
import 'trainee_project_updates_screen.dart';
import 'trainee_projects_assigned_screen.dart';
import 'trainee_tasks_assigned_screen.dart';
import '../hr/employee_leave_screen.dart';

class TraineeDashboard extends StatelessWidget {
  const TraineeDashboard({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final unread = appState.unreadTasksFor(UserRole.trainee);
        final btnWidth = (MediaQuery.of(context).size.width - 44) / 2;

        return Scaffold(
          backgroundColor: Colors.white,
          appBar: const KnrHeader(
            title: 'Trainee Dashboard',
            showBack: false,
            showProfileAndAlerts: true,
            notificationsPage: TraineeNotificationsScreen(),
            profilePage: TraineeProfileScreen(),
          ),
          body: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.only(bottom: 24),
            children: [
              const DashboardImageCarousel(
                imageUrls: [
                  'https://images.unsplash.com/photo-1600585154340-be6161a56a0c?w=800',
                  'https://images.unsplash.com/photo-1600596542815-ffad4c1539a9?w=800',
                ],
              ),
              const SizedBox(
                height: 110,
                child: DashboardBody(title: 'TRAINEE DASHBOARD'),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    SizedBox(
                      width: btnWidth,
                      height: 140,
                      child: DashboardSquareButton(
                        icon: Icons.people_outline,
                        label: 'Active Employees',
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                const TraineeActiveEmployeesScreen(),
                          ),
                        ),
                      ),
                    ),
                    SizedBox(
                      width: btnWidth,
                      height: 140,
                      child: DashboardSquareButton(
                        icon: Icons.track_changes,
                        label: 'Project Updates',
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const TraineeProjectUpdatesScreen(),
                          ),
                        ),
                      ),
                    ),
                    SizedBox(
                  width: btnWidth,
                  height: 140,
                  child: DashboardSquareButton(
                    icon: Icons.school_outlined,
                    label: 'My Training & ERP Overview',
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const ErpOperationsHub(),
                      ),
                    ),
                  ),
                ),
                SizedBox(
                      width: btnWidth,
                      height: 140,
                      child: DashboardSquareButton(
                        icon: Icons.event_available_outlined,
                        label: 'My Leave Requests',
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const EmployeeLeaveScreen(),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Expanded(
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          SizedBox(
                            width: double.infinity,
                            child: FilledButton.icon(
                              onPressed: () {
                                appState.markTasksRead(UserRole.trainee);
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        const TraineeTasksAssignedScreen(),
                                  ),
                                );
                              },
                              icon: const Icon(Icons.checklist),
                              label: const Text('TASKS ASSIGNED'),
                            ),
                          ),
                          Positioned(
                            right: -6,
                            top: -6,
                            child: UnreadBubbleBadge(count: unread),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                const TraineeProjectsAssignedScreen(),
                          ),
                        ),
                        icon: const Icon(Icons.apartment),
                        label: const Text('PROJECTS ASSIGNED'),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
