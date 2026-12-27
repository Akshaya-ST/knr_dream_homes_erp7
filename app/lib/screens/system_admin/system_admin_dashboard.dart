import 'package:flutter/material.dart';

import '../widgets/common.dart';
import 'system_admin_active_employees_screen.dart';
import 'system_admin_notifications_screen.dart';
import 'system_admin_profile_screen.dart';
import '../hr/employee_leave_screen.dart';

class SystemAdminDashboard extends StatelessWidget {
  const SystemAdminDashboard({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: const KnrHeader(
        title: 'System Admin Dashboard',
        showBack: false,
        showProfileAndAlerts: true,
        notificationsPage: SystemAdminNotificationsScreen(),
        profilePage: SystemAdminProfileScreen(),
      ),
      body: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          const SizedBox(
            height: 140,
            child: DashboardBody(title: 'SYSTEM ADMIN DASHBOARD'),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: SizedBox(
              width: double.infinity,
              height: 110,
              child: DashboardSquareButton(
                icon: Icons.people_outline,
                label: 'Active Employees',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const SystemAdminActiveEmployeesScreen(),
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: SizedBox(
              width: double.infinity,
              height: 100,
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
          ),
        ],
      ),
    );
  }
}
