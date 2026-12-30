import 'package:flutter/material.dart';

import '../../data/app_state.dart';
import '../../models/models.dart';
import '../widgets/common.dart';
import '../erp_operations_hub.dart';
import 'hr_admin_active_employees_screen.dart';
import 'hr_admin_employees_screen.dart';
import 'hr_employee_onboarding_screen.dart';
import 'hr_admin_notifications_screen.dart';
import 'hr_admin_profile_screen.dart';
import 'hr_admin_reports_screen.dart';
import 'hr_admin_project_updates_screen.dart';
import 'hr_admin_projects_assigned_screen.dart';
import 'hr_admin_tasks_assigned_screen.dart';
import 'hr_admin_attendance_leave_screen.dart';
import 'hr_operations_screen.dart';
import '../hr/employee_leave_screen.dart';

class HrAdminDashboard extends StatelessWidget {
  const HrAdminDashboard({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final unread = appState.unreadTasksFor(UserRole.hrAdmin);
        return Scaffold(
          backgroundColor: Colors.white,
          appBar: const KnrHeader(
            title: 'HR Admin Dashboard',
            showBack: false,
            showProfileAndAlerts: true,
            notificationsPage: HrAdminNotificationsScreen(),
            profilePage: HrAdminProfileScreen(),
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
                child: DashboardBody(title: 'HR ADMIN DASHBOARD'),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final availableWidth = constraints.maxWidth.isFinite
                        ? constraints.maxWidth
                        : MediaQuery.sizeOf(context).width - 32;
                    final btnWidth = ((availableWidth - 12) / 2)
                        .clamp(0.0, availableWidth)
                        .toDouble();
                    return Wrap(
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
                                const HrAdminActiveEmployeesScreen(),
                          ),
                        ),
                      ),
                    ),
                    SizedBox(
                      width: btnWidth,
                      height: 140,
                      child: DashboardSquareButton(
                        icon: Icons.badge_outlined,
                        label: 'Employee Directory',
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const HrAdminEmployeesScreen(),
                          ),
                        ),
                      ),
                    ),
                    SizedBox(
                      width: btnWidth,
                      height: 140,
                      child: DashboardSquareButton(
                        icon: Icons.how_to_reg_outlined,
                        label: 'Employee Onboarding',
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const HrEmployeeOnboardingScreen(),
                          ),
                        ),
                      ),
                    ),
                    SizedBox(
                      width: btnWidth,
                      height: 140,
                      child: DashboardSquareButton(
                        icon: Icons.analytics_outlined,
                        label: 'Workforce Reports',
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const HrAdminReportsScreen(),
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
                            builder: (_) => const HrAdminProjectUpdatesScreen(),
                          ),
                        ),
                      ),
                    ),
                    SizedBox(
                      width: btnWidth,
                      height: 140,
                      child: DashboardSquareButton(
                        icon: Icons.fact_check_outlined,
                        label: 'Attendance & Leave',
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                const HrAdminAttendanceLeaveScreen(),
                          ),
                        ),
                      ),
                    ),
                    SizedBox(
                      width: btnWidth,
                      height: 140,
                      child: DashboardSquareButton(
                        icon: Icons.calendar_month_outlined,
                        label: 'Shifts, Payroll & Documents',
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const HrOperationsScreen(),
                          ),
                        ),
                      ),
                    ),
                    SizedBox(
                    width: btnWidth,
                    height: 140,
                    child: DashboardSquareButton(
                      icon: Icons.hub_outlined,
                      label: 'Training & ERP Operations',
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
                    );
                  },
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
                                appState.markTasksRead(UserRole.hrAdmin);
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        const HrAdminTasksAssignedScreen(),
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
                                const HrAdminProjectsAssignedScreen(),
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
