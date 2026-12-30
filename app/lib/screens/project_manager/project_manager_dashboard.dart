import 'package:flutter/material.dart';

import '../widgets/common.dart';
import '../erp_operations_hub.dart';
import 'project_manager_active_employees_screen.dart';
import 'project_manager_allocate_project_screen.dart';
import 'project_manager_assign_work_screen.dart';
import 'project_manager_logs_screen.dart';
import 'project_manager_notifications_screen.dart';
import 'project_manager_profile_screen.dart';
import 'project_manager_project_updates_screen.dart';
import 'project_manager_projects_screen.dart';
import 'project_manager_tasks_screen.dart';
import 'project_manager_reports_screen.dart';
import 'project_completion_forecast_screen.dart';
import 'project_manager_update_details_screen.dart';
import '../site_engineer/site_engineer_quality_screen.dart';
import '../hr/employee_leave_screen.dart';

class ProjectManagerDashboard extends StatelessWidget {
  const ProjectManagerDashboard({super.key});

  @override
  Widget build(BuildContext context) {
    final btnWidth = ((MediaQuery.of(context).size.width - 44) / 2).clamp(0.0, 320.0);
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: const KnrHeader(
        title: 'Project Manager Dashboard',
        showBack: false,
        showProfileAndAlerts: true,
        notificationsPage: ProjectManagerNotificationsScreen(),
        profilePage: ProjectManagerProfileScreen(),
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
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 8),
            child: SizedBox(
              width: double.infinity,
              height: 52,
              child: FilledButton.icon(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const ProjectManagerProjectsScreen(),
                  ),
                ),
                icon: const Icon(Icons.apartment),
                label: const Text(
                  'PROJECTS',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.0,
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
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
                            const ProjectManagerActiveEmployeesScreen(),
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
                        builder: (_) =>
                            const ProjectManagerProjectUpdatesScreen(),
                      ),
                    ),
                  ),
                ),
                SizedBox(
                  width: btnWidth,
                  height: 140,
                  child: DashboardSquareButton(
                    icon: Icons.fact_check_outlined,
                    label: 'Quality & Handover',
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const SiteEngineerQualityScreen(),
                      ),
                    ),
                  ),
                ),
                SizedBox(
                  width: btnWidth,
                  height: 140,
                  child: DashboardSquareButton(
                    icon: Icons.assignment_ind_outlined,
                    label: 'Allocate Project',
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            const ProjectManagerAllocateProjectScreen(),
                      ),
                    ),
                  ),
                ),
                SizedBox(
                  width: btnWidth,
                  height: 140,
                  child: DashboardSquareButton(
                    icon: Icons.history,
                    label: 'Logs',
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const ProjectManagerLogsScreen(),
                      ),
                    ),
                  ),
                ),
                SizedBox(
                    width: btnWidth,
                    height: 140,
                    child: DashboardSquareButton(
                      icon: Icons.hub_outlined,
                      label: 'ERP Operations & Analytics',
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
                    icon: Icons.analytics_outlined,
                    label: 'Project Reports',
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const ProjectManagerReportsScreen(),
                      ),
                    ),
                  ),
                ),
                SizedBox(
                  width: btnWidth,
                  height: 140,
                  child: DashboardSquareButton(
                    icon: Icons.timeline_outlined,
                    label: 'Completion Forecast',
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const ProjectCompletionForecastScreen(),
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
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: SizedBox(
              width: double.infinity,
              height: 50,
              child: FilledButton.icon(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const ProjectManagerUpdateDetailsScreen(),
                  ),
                ),
                icon: const Icon(Icons.edit_note),
                label: const Text(
                  'UPDATE DETAILS',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.8,
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const ProjectManagerAssignWorkScreen(),
                  ),
                ),
                icon: const Icon(Icons.work_outline),
                label: const Text('ASSIGN WORK'),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const ProjectManagerTasksScreen(),
                  ),
                ),
                icon: const Icon(Icons.task_alt),
                label: const Text('VIEW TASKS'),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
