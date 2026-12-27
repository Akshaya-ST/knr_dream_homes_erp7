import 'package:flutter/material.dart';

import '../data/app_state.dart';
import '../models/models.dart';
import 'client/client_dashboard.dart';
import 'employee/employee_dashboard.dart';
import 'finance_officer/finance_officer_dashboard.dart';
import 'hr_admin/hr_admin_dashboard.dart';
import 'md/md_dashboard.dart';
import 'project_manager/project_manager_dashboard.dart';
import 'site_engineer/site_engineer_dashboard.dart';
import 'stock_purchase/stock_purchase_dashboard.dart';
import 'system_admin/system_admin_dashboard.dart';
import 'trainee/trainee_dashboard.dart';

class MainShell extends StatelessWidget {
  const MainShell({super.key});

  @override
  Widget build(BuildContext context) {
    final user = appState.currentUser;
    if (user == null) return const SizedBox.shrink();

    return switch (user.role) {
      UserRole.client => const ClientDashboard(),
      UserRole.managingDirector => const MdDashboard(),
      UserRole.superAdmin => const SystemAdminDashboard(),
      UserRole.hrAdmin => const HrAdminDashboard(),
      UserRole.siteEngineer => const SiteEngineerDashboard(),
      UserRole.financeOfficer => const FinanceOfficerDashboard(),
      UserRole.storePurchaseOfficer => const StockPurchaseDashboard(),
      UserRole.projectManager => const ProjectManagerDashboard(),
      UserRole.trainee => const TraineeDashboard(),
      UserRole.employee => const EmployeeDashboard(),
      
    };
  }
}