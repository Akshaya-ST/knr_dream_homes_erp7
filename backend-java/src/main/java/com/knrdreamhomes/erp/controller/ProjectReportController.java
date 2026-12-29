package com.knrdreamhomes.erp.controller;

import com.knrdreamhomes.erp.config.SecurityUtils;
import com.knrdreamhomes.erp.model.*;
import com.knrdreamhomes.erp.repository.*;
import com.knrdreamhomes.erp.service.ProjectService;
import com.knrdreamhomes.erp.service.RbacService;
import java.math.BigDecimal;
import java.time.LocalDate;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import org.springframework.format.annotation.DateTimeFormat;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.*;

@RestController
@RequestMapping("/api/projects/{projectId}/reports")
public class ProjectReportController {
  private final ProjectRepository projects;
  private final TaskRepository tasks;
  private final TaskWorklogRepository worklogs;
  private final ProjectMilestoneRepository milestones;
  private final ProjectResourceAllocationRepository allocations;
  private final ProjectRiskRepository risks;
  private final FinanceTransactionRepository finance;
  private final ProjectService access;
  private final RbacService rbac;

  public ProjectReportController(ProjectRepository projects, TaskRepository tasks,
      TaskWorklogRepository worklogs, ProjectMilestoneRepository milestones,
      ProjectResourceAllocationRepository allocations, ProjectRiskRepository risks,
      FinanceTransactionRepository finance, ProjectService access, RbacService rbac) {
    this.projects=projects; this.tasks=tasks; this.worklogs=worklogs; this.milestones=milestones;
    this.allocations=allocations; this.risks=risks; this.finance=finance; this.access=access; this.rbac=rbac;
  }

  @GetMapping("/summary")
  public Map<String,Object> summary(@PathVariable String projectId, Authentication auth,
      @RequestParam(required=false) @DateTimeFormat(iso=DateTimeFormat.ISO.DATE) LocalDate from,
      @RequestParam(required=false) @DateTimeFormat(iso=DateTimeFormat.ISO.DATE) LocalDate to) {
    String actor=SecurityUtils.userId(auth), role=SecurityUtils.role(auth);
    rbac.requirePermission(role,"projects","view");
    if(!rbac.isAtLeast(role,"projectManager")) throw new SecurityException("Project Manager access is required");
    access.requireProjectAccess(projectId,actor,role);
    LocalDate end=to==null?LocalDate.now():to, start=from==null?end.withDayOfMonth(1):from;
    if(start.isAfter(end) || start.plusDays(366).isBefore(end)) throw new IllegalArgumentException("Report range must be valid and no longer than one year.");
    Project project=projects.findById(projectId).orElseThrow(()->new java.util.NoSuchElementException("Project not found"));
    List<TaskItem> projectTasks=tasks.findAll().stream().filter(t->projectId.equals(t.getProjectId())).toList();
    long completed=projectTasks.stream().filter(TaskItem::isDone).count();
    long overdue=projectTasks.stream().filter(t->!t.isDone() && t.getDueDate()!=null && t.getDueDate().isBefore(LocalDate.now())).count();
    double avgProgress=projectTasks.isEmpty()?0:projectTasks.stream().mapToInt(TaskItem::getProgressPercent).average().orElse(0);
    List<TaskWorklog> logs=worklogs.findByProjectIdAndWorkDateBetweenOrderByWorkDateDescCreatedAtDesc(projectId,start,end);
    BigDecimal totalHours=logs.stream().map(TaskWorklog::getHours).reduce(BigDecimal.ZERO,BigDecimal::add);
    Map<String,BigDecimal> hoursByEmployee=new LinkedHashMap<>();
    logs.forEach(w->hoursByEmployee.merge(w.getEmployeeName(),w.getHours(),BigDecimal::add));
    List<ProjectMilestone> milestoneRows=milestones.findByProjectIdOrderByTargetDateAscIdAsc(projectId);
    List<ProjectRisk> riskRows=risks.findByProjectIdOrderByUpdatedAtDesc(projectId);
    List<ProjectResourceAllocation> allocationRows=allocations.findByProjectIdOrderByStartDateAsc(projectId);
    List<FinanceTransaction> transactions=finance.findByProjectIdOrderByTxnDateDesc(projectId).stream()
        .filter(t->t.getTxnDate()==null || (!t.getTxnDate().isBefore(start)&&!t.getTxnDate().isAfter(end)))
        .toList();
    long income=transactions.stream().filter(FinanceTransaction::isIncome).filter(t->"approved".equalsIgnoreCase(t.getStatus())).mapToLong(FinanceTransaction::getAmount).sum();
    long expense=transactions.stream().filter(t->!t.isIncome()).filter(t->"approved".equalsIgnoreCase(t.getStatus())).mapToLong(FinanceTransaction::getAmount).sum();
    Map<String,Object> result=new LinkedHashMap<>();
    result.put("project",project); result.put("from",start); result.put("to",end);
    result.put("taskCount",projectTasks.size()); result.put("completedTasks",completed);
    result.put("openTasks",projectTasks.size()-completed); result.put("overdueTasks",overdue);
    result.put("averageTaskProgress",Math.round(avgProgress*10.0)/10.0);
    result.put("worklogCount",logs.size()); result.put("totalWorklogHours",totalHours);
    result.put("hoursByEmployee",hoursByEmployee); result.put("worklogs",logs);
    result.put("milestones",milestoneRows); result.put("risks",riskRows); result.put("resourceAllocations",allocationRows);
    result.put("approvedIncome",income); result.put("approvedExpenses",expense); result.put("netCashMovement",income-expense);
    result.put("financeTransactions",transactions);
    return result;
  }
}