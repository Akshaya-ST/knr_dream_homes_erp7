package com.knrdreamhomes.erp.controller;

import com.knrdreamhomes.erp.config.SecurityUtils;
import com.knrdreamhomes.erp.model.EmployeeTimesheet;
import com.knrdreamhomes.erp.model.Project;
import com.knrdreamhomes.erp.model.TaskWorklog;
import com.knrdreamhomes.erp.model.User;
import com.knrdreamhomes.erp.repository.EmployeeTimesheetRepository;
import com.knrdreamhomes.erp.repository.ProjectRepository;
import com.knrdreamhomes.erp.repository.TaskWorklogRepository;
import com.knrdreamhomes.erp.repository.UserRepository;
import com.knrdreamhomes.erp.service.AuditService;
import com.knrdreamhomes.erp.service.NotificationService;
import com.knrdreamhomes.erp.service.ProjectActivityService;
import com.knrdreamhomes.erp.service.ProjectService;
import com.knrdreamhomes.erp.service.RbacService;
import java.math.BigDecimal;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.NoSuchElementException;
import java.util.Objects;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.Authentication;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.*;

@RestController
@RequestMapping("/api")
public class EmployeeTimesheetController {
  private final EmployeeTimesheetRepository timesheets;
  private final TaskWorklogRepository worklogs;
  private final UserRepository users;
  private final ProjectRepository projectsRepo;
  private final ProjectService projects;
  private final RbacService rbac;
  private final NotificationService notifications;
  private final AuditService audit;
  private final ProjectActivityService activity;

  public EmployeeTimesheetController(EmployeeTimesheetRepository timesheets,
      TaskWorklogRepository worklogs, UserRepository users, ProjectRepository projectsRepo,
      ProjectService projects, RbacService rbac, NotificationService notifications,
      AuditService audit, ProjectActivityService activity) {
    this.timesheets=timesheets; this.worklogs=worklogs; this.users=users;
    this.projectsRepo=projectsRepo; this.projects=projects; this.rbac=rbac;
    this.notifications=notifications; this.audit=audit; this.activity=activity;
  }

  @GetMapping("/timesheets/me")
  public Map<String,Object> myTimesheets(Authentication auth) {
    String userId=SecurityUtils.userId(auth);
    List<Map<String,Object>> rows=timesheets.findByUserIdOrderBySubmittedAtDesc(userId)
        .stream().map(this::summary).toList();
    return Map.of("items", rows);
  }

  @PostMapping("/timesheets/submit")
  @Transactional
  public ResponseEntity<Map<String,Object>> submit(@RequestBody Map<String,Object> body, Authentication auth) {
    String userId=SecurityUtils.userId(auth), role=SecurityUtils.role(auth);
    String projectId=Objects.toString(body.get("projectId"), "").trim();
    LocalDate from=parseDate(body.get("from"), "from"), to=parseDate(body.get("to"), "to");
    validatePeriod(from,to);
    projects.requireProjectAccess(projectId,userId,role);
    projects.requireUserAssignedToProject(projectId,userId);
    User employee=users.findById(userId).orElseThrow(()->new NoSuchElementException("Employee account not found"));
    Project project=projectsRepo.findById(projectId).orElseThrow(()->new NoSuchElementException("Project not found"));
    List<TaskWorklog> entries=worklogs.findByProjectIdAndWorkDateBetweenOrderByWorkDateDescCreatedAtDesc(projectId,from,to)
        .stream().filter(w->userId.equals(w.getUserId())).toList();
    if(entries.isEmpty()) throw new IllegalArgumentException("There are no worklog entries for this project and period.");
    EmployeeTimesheet sheet=timesheets.findByProjectIdAndUserIdAndPeriodStartAndPeriodEnd(projectId,userId,from,to)
        .orElseGet(EmployeeTimesheet::new);
    if("SUBMITTED".equals(sheet.getStatus()) || "APPROVED".equals(sheet.getStatus()))
      throw new IllegalArgumentException("This timesheet period has already been submitted or approved.");
    sheet.setProjectId(projectId); sheet.setUserId(userId); sheet.setEmployeeName(employee.getFullName());
    sheet.setPeriodStart(from); sheet.setPeriodEnd(to); sheet.setStatus("SUBMITTED");
    sheet.setSubmittedAt(LocalDateTime.now()); sheet.setReviewedBy(null); sheet.setReviewedAt(null); sheet.setRemarks(null);
    EmployeeTimesheet saved=timesheets.save(sheet);
    String detail=employee.getFullName()+" submitted "+entries.size()+" worklog entries ("+hours(entries)+" hours) for "+from+" to "+to+".";
    activity.record(projectId,userId,"TIMESHEET_SUBMITTED","Employee timesheet submitted",detail);
    audit.log(userId,employee.getFullName(),"timesheetSubmitted","Submitted timesheet "+saved.getId()+" for project "+projectId);
    notifications.notifyRole("projectManager","Timesheet awaiting approval",employee.getFullName()+" submitted a timesheet for "+project.getName()+".","task","normal");
    return ResponseEntity.status(HttpStatus.CREATED).body(summary(saved));
  }

  @GetMapping("/projects/{projectId}/timesheets")
  public Map<String,Object> projectTimesheets(@PathVariable String projectId, Authentication auth) {
    String userId=SecurityUtils.userId(auth), role=SecurityUtils.role(auth);
    rbac.requirePermission(role,"projects","view");
    if(!rbac.isAtLeast(role,"projectManager")) throw new SecurityException("Project Manager access is required");
    projects.requireProjectAccess(projectId,userId,role);
    List<Map<String,Object>> rows=timesheets.findByProjectIdOrderBySubmittedAtDesc(projectId).stream()
        .map(this::summary).toList();
    return Map.of("items",rows);
  }

  @GetMapping("/projects/{projectId}/timesheets/pending")
  public Map<String,Object> pending(@PathVariable String projectId, Authentication auth) {
    String userId=SecurityUtils.userId(auth), role=SecurityUtils.role(auth);
    rbac.requirePermission(role,"projects","view");
    if(!rbac.isAtLeast(role,"projectManager")) throw new SecurityException("Project Manager access is required");
    projects.requireProjectAccess(projectId,userId,role);
    List<Map<String,Object>> rows=timesheets.findByProjectIdAndStatusOrderBySubmittedAtAsc(projectId,"SUBMITTED")
        .stream().map(this::summary).toList();
    return Map.of("items",rows);
  }

  @PatchMapping("/timesheets/{timesheetId}/review")
  @Transactional
  public Map<String,Object> review(@PathVariable Long timesheetId, @RequestBody Map<String,Object> body, Authentication auth) {
    String reviewer=SecurityUtils.userId(auth), role=SecurityUtils.role(auth);
    if(!rbac.isAtLeast(role,"projectManager")) throw new SecurityException("Project Manager access is required");
    EmployeeTimesheet sheet=timesheets.findById(timesheetId).orElseThrow(()->new NoSuchElementException("Timesheet not found"));
    rbac.requirePermission(role,"projects","edit");
    projects.requireProjectAccess(sheet.getProjectId(),reviewer,role);
    if(!"SUBMITTED".equals(sheet.getStatus())) throw new IllegalArgumentException("Only submitted timesheets can be reviewed.");
    String status=Objects.toString(body.get("status"),"").trim().toUpperCase();
    String remarks=Objects.toString(body.get("remarks"),"").trim();
    if(!List.of("APPROVED","REJECTED").contains(status)) throw new IllegalArgumentException("Status must be APPROVED or REJECTED.");
    if("REJECTED".equals(status) && remarks.isBlank()) throw new IllegalArgumentException("Remarks are required when rejecting a timesheet.");
    if(remarks.length()>2000) throw new IllegalArgumentException("Remarks must be 2000 characters or fewer.");
    sheet.setStatus(status); sheet.setReviewedBy(reviewer); sheet.setReviewedAt(LocalDateTime.now()); sheet.setRemarks(remarks.isBlank()?null:remarks);
    EmployeeTimesheet saved=timesheets.save(sheet);
    notifications.notifyUser(sheet.getUserId(),"Timesheet "+status.toLowerCase(), "Your timesheet for "+sheet.getProjectId()+" ("+sheet.getPeriodStart()+" to "+sheet.getPeriodEnd()+") was "+status.toLowerCase()+(remarks.isBlank()?"":": "+remarks),"task","normal");
    audit.log(reviewer,reviewer,"timesheet"+status,"Timesheet "+timesheetId+" "+status);
    activity.record(sheet.getProjectId(),reviewer,"TIMESHEET_"+status,"Timesheet "+status,sheet.getEmployeeName()+" timesheet for "+sheet.getPeriodStart()+" to "+sheet.getPeriodEnd()+" was "+status+".");
    return summary(saved);
  }

  private Map<String,Object> summary(EmployeeTimesheet sheet) {
    List<TaskWorklog> rows=worklogs.findByProjectIdAndWorkDateBetweenOrderByWorkDateDescCreatedAtDesc(
        sheet.getProjectId(),sheet.getPeriodStart(),sheet.getPeriodEnd()).stream()
        .filter(w->sheet.getUserId().equals(w.getUserId())).toList();
    Map<String,Object> map=new LinkedHashMap<>();
    map.put("id",sheet.getId()); map.put("projectId",sheet.getProjectId()); map.put("userId",sheet.getUserId());
    map.put("employeeName",sheet.getEmployeeName()); map.put("periodStart",sheet.getPeriodStart());
    map.put("periodEnd",sheet.getPeriodEnd()); map.put("status",sheet.getStatus()); map.put("submittedAt",sheet.getSubmittedAt());
    map.put("reviewedBy",sheet.getReviewedBy()); map.put("reviewedAt",sheet.getReviewedAt()); map.put("remarks",sheet.getRemarks());
    map.put("entryCount",rows.size()); map.put("totalHours",hours(rows));
    return map;
  }
  private BigDecimal hours(List<TaskWorklog> rows){return rows.stream().map(TaskWorklog::getHours).reduce(BigDecimal.ZERO,BigDecimal::add);}
  private LocalDate parseDate(Object value,String field){try{return LocalDate.parse(Objects.toString(value,""));}catch(RuntimeException e){throw new IllegalArgumentException("A valid "+field+" date in YYYY-MM-DD format is required.");}}
  private void validatePeriod(LocalDate from,LocalDate to){
    if(from.isAfter(to)) throw new IllegalArgumentException("Start date cannot be after end date.");
    if(from.plusDays(31).isBefore(to)) throw new IllegalArgumentException("Timesheet periods are limited to 32 days.");
    if(to.isAfter(LocalDate.now())) throw new IllegalArgumentException("Timesheet end date cannot be in the future.");
  }
}