import 'package:flutter/material.dart';

import '../../data/app_state.dart';
import '../../models/models.dart';
import '../widgets/common.dart';
import '../erp_operations_hub.dart';
import 'stock_purchase_active_employees_screen.dart';
import 'stock_purchase_materials_screen.dart';
import 'stock_purchase_reports_screen.dart';
import 'stock_purchase_notifications_screen.dart';
import 'stock_purchase_profile_screen.dart';
import 'stock_purchase_project_updates_screen.dart';
import 'stock_purchase_projects_assigned_screen.dart';
import 'stock_purchase_tasks_assigned_screen.dart';
import '../hr/employee_leave_screen.dart';

class StockPurchaseDashboard extends StatelessWidget {
  const StockPurchaseDashboard({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final unread = appState.unreadTasksFor(UserRole.storePurchaseOfficer);
        final btnWidth = (MediaQuery.of(context).size.width - 44) / 2;

        return Scaffold(
          backgroundColor: Colors.white,
          appBar: const KnrHeader(
            title: 'Stock / Purchase Dashboard',
            showBack: false,
            showProfileAndAlerts: true,
            notificationsPage: StockPurchaseNotificationsScreen(),
            profilePage: StockPurchaseProfileScreen(),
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
                child: DashboardBody(
                  title: 'STOCK / PURCHASE OFFICER DASHBOARD',
                ),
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
                                const StockPurchaseActiveEmployeesScreen(),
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
                                const StockPurchaseProjectUpdatesScreen(),
                          ),
                        ),
                      ),
                    ),
                    SizedBox(
                      width: btnWidth,
                      height: 140,
                      child: DashboardSquareButton(
                        icon: Icons.inventory_2_outlined,
                        label: 'Materials & Inventory',
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                const StockPurchaseMaterialsScreen(),
                          ),
                        ),
                      ),
                    ),
                    SizedBox(
                      width: btnWidth,
                      height: 140,
                      child: DashboardSquareButton(
                        icon: Icons.analytics_outlined,
                        label: 'Inventory Reports',
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const StockPurchaseReportsScreen(),
                          ),
                        ),
                      ),
                    ),
                    SizedBox(
                    width: btnWidth,
                    height: 140,
                    child: DashboardSquareButton(
                      icon: Icons.hub_outlined,
                      label: 'Procurement & ERP Operations',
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
                                appState.markTasksRead(
                                    UserRole.storePurchaseOfficer);
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        const StockPurchaseTasksAssignedScreen(),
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
                                const StockPurchaseProjectsAssignedScreen(),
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
