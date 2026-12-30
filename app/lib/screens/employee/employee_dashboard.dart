import 'package:flutter/material.dart';

import '../hr/employee_leave_screen.dart';
import '../hr/attendance_regularization_screen.dart';
import '../hr_admin/hr_operations_screen.dart';
import '../widgets/common.dart';
import '../erp_operations_hub.dart';
import '../widgets/employee_work_screen.dart';

class EmployeeDashboard extends StatelessWidget {
  const EmployeeDashboard({super.key});

  @override
  Widget build(BuildContext context) {
    final width = ((MediaQuery.of(context).size.width - 44) / 2).clamp(0.0, 320.0);
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: const KnrHeader(
        title: 'Employee Dashboard',
        showBack: false,
        showProfileAndAlerts: true,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const SizedBox(
            height: 110,
            child: DashboardBody(title: 'EMPLOYEE DASHBOARD'),
          ),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              SizedBox(
                width: width,
                height: 140,
                child: DashboardSquareButton(
                  icon: Icons.apartment_outlined,
                  label: 'My Projects & Tasks',
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const EmployeeWorkScreen(
                        title: 'My Projects & Assigned Work',
                      ),
                    ),
                  ),
                ),
              ),
              SizedBox(
                width: width,
                height: 140,
                child: DashboardSquareButton(
                  icon: Icons.calendar_month_outlined,
                  label: 'My Schedule, Payroll & Documents',
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const HrOperationsScreen(),
                    ),
                  ),
                ),
              ),
              SizedBox(
                width: width,
                height: 140,
                child: DashboardSquareButton(
                  icon: Icons.fact_check_outlined,
                  label: 'Attendance Correction',
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const AttendanceRegularizationScreen(),
                    ),
                  ),
                ),
              ),
              SizedBox(
                  width: width,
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
                width: width,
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
        ],
      ),
    );
  }
}
