import 'package:flutter/material.dart';

import '../../data/app_state.dart';
import '../../models/models.dart';
import '../widgets/common.dart';
import '../erp_operations_hub.dart';
import 'finance_officer_active_employees_screen.dart';
import 'finance_officer_notifications_screen.dart';
import 'finance_officer_profile_screen.dart';
import 'finance_officer_project_updates_screen.dart';
import 'finance_officer_projects_assigned_screen.dart';
import 'finance_officer_tasks_assigned_screen.dart';
import 'finance_officer_transactions_screen.dart';
import 'finance_officer_project_finance_screen.dart';
import 'finance_officer_reports_screen.dart';
import '../hr/employee_leave_screen.dart';

class FinanceOfficerDashboard extends StatelessWidget {
  const FinanceOfficerDashboard({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final unread = appState.unreadTasksFor(UserRole.financeOfficer);
        final btnWidth = (MediaQuery.of(context).size.width - 44) / 2;

        return Scaffold(
          backgroundColor: Colors.white,
          appBar: const KnrHeader(
            title: 'Finance Officer Dashboard',
            showBack: false,
            showProfileAndAlerts: true,
            notificationsPage: FinanceOfficerNotificationsScreen(),
            profilePage: FinanceOfficerProfileScreen(),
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
                child: DashboardBody(title: 'FINANCE OFFICER DASHBOARD'),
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
                                const FinanceOfficerActiveEmployeesScreen(),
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
                                const FinanceOfficerProjectUpdatesScreen(),
                          ),
                        ),
                      ),
                    ),
                    SizedBox(
                      width: btnWidth,
                      height: 140,
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          SizedBox(
                            width: double.infinity,
                            height: double.infinity,
                            child: DashboardSquareButton(
                              icon: Icons.checklist,
                              label: 'Tasks Assigned',
                              onTap: () {
                                appState.markTasksRead(UserRole.financeOfficer);
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        const FinanceOfficerTasksAssignedScreen(),
                                  ),
                                );
                              },
                            ),
                          ),
                          Positioned(
                            right: -4,
                            top: -4,
                            child: UnreadBubbleBadge(count: unread),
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
                    SizedBox(
                      width: btnWidth,
                      height: 140,
                      child: DashboardSquareButton(
                        icon: Icons.apartment,
                        label: 'Projects Assigned',
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                const FinanceOfficerProjectsAssignedScreen(),
                          ),
                        ),
                      ),
                    ),
                    SizedBox(
                    width: btnWidth,
                    height: 140,
                    child: DashboardSquareButton(
                      icon: Icons.hub_outlined,
                      label: 'Finance & ERP Analytics',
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
                        icon: Icons.account_balance_wallet_outlined,
                        label: 'Finance Transactions',
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                const FinanceOfficerTransactionsScreen(),
                          ),
                        ),
                      ),
                    ),
                    SizedBox(
                      width: btnWidth,
                      height: 140,
                      child: DashboardSquareButton(
                        icon: Icons.request_quote_outlined,
                        label: 'Project Finance',
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                const FinanceOfficerProjectFinanceScreen(),
                          ),
                        ),
                      ),
                    ),
                    SizedBox(
                      width: btnWidth,
                      height: 140,
                      child: DashboardSquareButton(
                        icon: Icons.analytics_outlined,
                        label: 'Finance Reports',
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const FinanceOfficerReportsScreen(),
                          ),
                        ),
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
