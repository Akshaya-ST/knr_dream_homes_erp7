package com.knrdreamhomes.erp.service;

import java.time.LocalDateTime;
import java.util.List;
import java.util.Map;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Service;

import com.knrdreamhomes.erp.model.Notification;
import com.knrdreamhomes.erp.repository.NotificationRepository;

/**
 * Sends daily in-app reminders for operational records that need attention.
 * Notifications are deduplicated for 22 hours so repeated scheduler executions
 * do not flood the same recipient with identical reminders.
 */
@Service
public class AutomatedReminderService {
  private static final Logger log = LoggerFactory.getLogger(AutomatedReminderService.class);
  private final JdbcTemplate jdbc;
  private final NotificationService notifications;
  private final NotificationRepository notificationRepository;

  public AutomatedReminderService(JdbcTemplate jdbc, NotificationService notifications,
      NotificationRepository notificationRepository) {
    this.jdbc = jdbc;
    this.notifications = notifications;
    this.notificationRepository = notificationRepository;
  }

  @Scheduled(cron = "0 0 8 * * *", zone = "Asia/Kolkata")
  public void sendDailyReminders() {
    runSafely("task deadlines", this::remindTasks);
    runSafely("supplier invoices", this::remindInvoices);
    runSafely("site inspections", this::remindInspections);
    runSafely("equipment maintenance", this::remindEquipmentMaintenance);
    runSafely("employee training", this::remindTraining);
    runSafely("timesheet approvals", this::remindTimesheets);
    runSafely("purchase approvals", this::remindPurchaseRequests);
    runSafely("employee document expiry", this::remindEmployeeDocuments);
  }

  private void runSafely(String category, Runnable reminder) {
    try {
      reminder.run();
    } catch (Exception ex) {
      log.error("Unable to generate {} reminders", category, ex);
    }
  }

  private void remindTasks() {
    List<Map<String,Object>> rows = jdbc.queryForList(
        "SELECT id,title,assigned_to,due_date FROM tasks WHERE done=FALSE AND assigned_to IS NOT NULL AND due_date IS NOT NULL AND due_date<=CURRENT_DATE+2");
    for (Map<String,Object> row : rows) {
      String due = value(row,"due_date");
      boolean overdue = !due.isEmpty() && java.sql.Date.valueOf(due).toLocalDate().isBefore(java.time.LocalDate.now());
      String title = overdue ? "Overdue task reminder" : "Task deadline approaching";
      String body = "Task '" + value(row,"title") + "' (ID " + value(row,"id") + ") is " +
          (overdue ? "overdue" : "due on " + due) + ". Please review its status.";
      notifyUser(value(row,"assigned_to"),title,body,"task",overdue ? "high" : "normal");
    }
  }

  private void remindInvoices() {
    List<Map<String,Object>> rows = jdbc.queryForList(
        "SELECT id,invoice_number,due_date,amount-paid_amount AS outstanding FROM supplier_invoices " +
        "WHERE status NOT IN ('PAID','CANCELLED') AND due_date IS NOT NULL AND due_date<=CURRENT_DATE+3");
    for (Map<String,Object> row : rows) {
      String due = value(row,"due_date");
      boolean overdue = java.sql.Date.valueOf(due).toLocalDate().isBefore(java.time.LocalDate.now());
      notifyRole("financeOfficer",overdue ? "Overdue supplier invoice" : "Supplier invoice due soon",
          "Invoice " + value(row,"invoice_number") + " (ID " + value(row,"id") +
          ") has outstanding balance " + value(row,"outstanding") + " and due date " + due + ".",
          "finance",overdue ? "high" : "normal");
    }
  }

  private void remindInspections() {
    List<Map<String,Object>> rows = jdbc.queryForList(
        "SELECT id,title,scheduled_on,inspector_id FROM site_inspections " +
        "WHERE status IN ('SCHEDULED','IN_PROGRESS','FOLLOW_UP') AND scheduled_on<=CURRENT_DATE+2");
    for (Map<String,Object> row : rows) {
      String body = "Inspection '" + value(row,"title") + "' (ID " + value(row,"id") +
          ") is scheduled for " + value(row,"scheduled_on") + ". Please update its status and findings.";
      String inspector = value(row,"inspector_id");
      if (!inspector.isBlank()) notifyUser(inspector,"Site inspection reminder",body,"inspection","normal");
      else notifyRole("siteEngineer","Site inspection requires attention",body,"inspection","normal");
    }
  }

  private void remindEquipmentMaintenance() {
    List<Map<String,Object>> rows = jdbc.queryForList(
        "SELECT m.id,m.equipment_id,m.next_due_date,e.asset_name FROM equipment_maintenance m " +
        "JOIN equipment_assets e ON e.id=m.equipment_id " +
        "WHERE m.next_due_date IS NOT NULL AND m.next_due_date<=CURRENT_DATE+7");
    for (Map<String,Object> row : rows) {
      notifyRole("siteEngineer","Equipment maintenance due",
          "Maintenance for '" + value(row,"asset_name") + "' (equipment ID " +
          value(row,"equipment_id") + ") is due on " + value(row,"next_due_date") + ".",
          "maintenance","normal");
    }
  }

  private void remindTraining() {
    List<Map<String,Object>> rows = jdbc.queryForList(
        "SELECT r.id,r.user_id,r.due_date,c.title FROM employee_training_records r " +
        "JOIN training_courses c ON c.id=r.course_id " +
        "WHERE r.status IN ('ASSIGNED','IN_PROGRESS') AND r.due_date IS NOT NULL AND r.due_date<=CURRENT_DATE+3");
    for (Map<String,Object> row : rows) {
      String due = value(row,"due_date");
      boolean overdue = java.sql.Date.valueOf(due).toLocalDate().isBefore(java.time.LocalDate.now());
      notifyUser(value(row,"user_id"),overdue ? "Training overdue" : "Training due soon",
          "Training '" + value(row,"title") + "' (assignment ID " + value(row,"id") +
          ") is " + (overdue ? "overdue" : "due on " + due) + ". Please update its completion status.",
          "training",overdue ? "high" : "normal");
    }
  }

  private void remindTimesheets() {
    List<Map<String,Object>> rows = jdbc.queryForList(
        "SELECT id,employee_name,project_id,period_start,period_end FROM employee_timesheets " +
        "WHERE status='SUBMITTED' AND submitted_at<CURRENT_TIMESTAMP-INTERVAL '48 hours'");
    for (Map<String,Object> row : rows) {
      notifyRole("projectManager","Timesheet awaiting review",
          value(row,"employee_name") + " has a submitted timesheet (ID " + value(row,"id") +
          ") for project " + value(row,"project_id") + ", period " + value(row,"period_start") +
          " to " + value(row,"period_end") + ". Review is pending for more than 48 hours.",
          "timesheet","normal");
    }
  }


  private void remindEmployeeDocuments() {
    List<Map<String,Object>> rows = jdbc.queryForList(
        "SELECT id,user_id,employee_name,document_type,file_name,expiry_date " +
        "FROM employee_documents WHERE expiry_date IS NOT NULL " +
        "AND expiry_date<=CURRENT_DATE+30 ORDER BY expiry_date ASC");
    for (Map<String,Object> row : rows) {
      String expiry = value(row,"expiry_date");
      java.time.LocalDate date = java.sql.Date.valueOf(expiry).toLocalDate();
      boolean expired = date.isBefore(java.time.LocalDate.now());
      String title = expired ? "Employee document expired" : "Employee document expiring soon";
      String body = value(row,"document_type") + " for " + value(row,"employee_name") +
          " (document ID " + value(row,"id") + ") " +
          (expired ? "expired on " : "expires on ") + expiry +
          ". Please arrange renewal and update the document record.";
      notifyRole("hrAdmin",title,body,"hr",expired ? "high" : "normal");
      notifyUser(value(row,"user_id"),title,body,"hr",expired ? "high" : "normal");
    }
  }

  private void remindPurchaseRequests() {
    List<Map<String,Object>> rows = jdbc.queryForList(
        "SELECT id,item_name,project_id,created_at FROM purchase_requests " +
        "WHERE status='SUBMITTED' AND created_at<CURRENT_TIMESTAMP-INTERVAL '24 hours'");
    for (Map<String,Object> row : rows) {
      notifyRole("projectManager","Purchase request awaiting approval",
          "Purchase request '" + value(row,"item_name") + "' (ID " + value(row,"id") +
          ") for project " + value(row,"project_id") + " has been awaiting review for more than 24 hours.",
          "procurement","normal");
    }
  }

  private void notifyUser(String userId,String title,String body,String kind,String priority) {
    if (userId == null || userId.isBlank()) return;
    LocalDateTime since = LocalDateTime.now().minusHours(22);
    if (!notificationRepository.existsByUserIdAndTitleAndBodyAndCreatedAtAfter(userId,title,body,since)) {
      notifications.notifyUser(userId,title,body,kind,priority);
    }
  }

  private void notifyRole(String role,String title,String body,String kind,String priority) {
    if (role == null || role.isBlank()) return;
    LocalDateTime since = LocalDateTime.now().minusHours(22);
    if (!notificationRepository.existsByUserRoleAndTitleAndBodyAndCreatedAtAfter(role,title,body,since)) {
      notifications.notifyRole(role,title,body,kind,priority);
    }
  }

  private String value(Map<String,Object> row,String key) {
    Object value = row.get(key);
    return value == null ? "" : value.toString();
  }
}
