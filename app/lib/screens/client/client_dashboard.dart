import 'package:flutter/material.dart';

import '../widgets/common.dart';
import 'client_active_employees_screen.dart';
import 'client_notifications_screen.dart';
import 'client_profile_screen.dart';
import 'client_project_updates_screen.dart';
import 'client_projects_screen.dart';

class ClientDashboard extends StatelessWidget {
  const ClientDashboard({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: const KnrHeader(
        title: 'Client Dashboard',
        showBack: false,
        showProfileAndAlerts: true,
        notificationsPage: ClientNotificationsScreen(),
        profilePage: ClientProfileScreen(),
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
            child: DashboardBody(title: 'CLIENT DASHBOARD'),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                SizedBox(
                  width: (MediaQuery.of(context).size.width - 44) / 2,
                  height: 140,
                  child: DashboardSquareButton(
                    icon: Icons.home_work_outlined,
                    label: 'My Projects',
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const ClientProjectsScreen(),
                      ),
                    ),
                  ),
                ),
                SizedBox(
                  width: (MediaQuery.of(context).size.width - 44) / 2,
                  height: 140,
                  child: DashboardSquareButton(
                    icon: Icons.people_outline,
                    label: 'Active Employees',
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const ClientActiveEmployeesScreen(),
                      ),
                    ),
                  ),
                ),
                SizedBox(
                  width: (MediaQuery.of(context).size.width - 44) / 2,
                  height: 140,
                  child: DashboardSquareButton(
                    icon: Icons.track_changes,
                    label: 'Project Updates',
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const ClientProjectUpdatesScreen(),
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
  }
}
