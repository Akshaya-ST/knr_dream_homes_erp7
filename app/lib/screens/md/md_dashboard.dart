import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../data/app_state.dart';
import '../widgets/common.dart';
import '../erp_operations_hub.dart';
import 'md_active_employees_screen.dart';
import 'md_all_audit_screen.dart';
import 'md_approvals_screen.dart';
import 'md_notifications_screen.dart';
import 'md_profile_screen.dart';
import 'md_project_updates_screen.dart';
import 'md_projects_screen.dart';
import '../hr/employee_leave_screen.dart';

class MdDashboard extends StatefulWidget {
  const MdDashboard({super.key});

  @override
  State<MdDashboard> createState() => _MdDashboardState();
}

class _MdDashboardState extends State<MdDashboard> {
  @override
  void initState() {
    super.initState();
    appState.refreshApprovalsRemote();
    appState.refreshProjectsRemote();
  }

  @override
  Widget build(BuildContext context) {
    final btnWidth = ((MediaQuery.of(context).size.width - 44) / 2).clamp(0.0, 320.0);
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final pendingApprovals = appState.pendingMdApprovalsCount;

        return Scaffold(
          backgroundColor: Colors.white,
          appBar: const KnrHeader(
            title: 'MD / Owner Dashboard',
            showBack: false,
            showProfileAndAlerts: true,
            notificationsPage: MdNotificationsScreen(),
            profilePage: MdProfileScreen(),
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
                            builder: (_) => const MdActiveEmployeesScreen(),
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
                            builder: (_) => const MdProjectUpdatesScreen(),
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
                    SizedBox(
                    width: btnWidth,
                    height: 140,
                    child: DashboardSquareButton(
                      icon: Icons.hub_outlined,
                      label: 'ERP Analytics & Operations',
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
                        icon: Icons.apartment_outlined,
                        label: 'Projects',
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const MdProjectsScreen(),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: KnrColors.primary,
                        ),
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const MdApprovalsScreen(),
                          ),
                        ),
                        icon: const Icon(Icons.fact_check_outlined),
                        label: const Text(
                          'WAITING FOR APPROVAL',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.8,
                          ),
                        ),
                      ),
                    ),
                    if (pendingApprovals > 0)
                      Positioned(
                        right: -6,
                        top: -8,
                        child: UnreadBubbleBadge(count: pendingApprovals),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const MdAllAuditScreen(),
                      ),
                    ),
                    icon: const Icon(Icons.history),
                    label: const Text('ALL AUDIT'),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
