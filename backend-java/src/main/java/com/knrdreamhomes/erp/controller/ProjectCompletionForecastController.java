package com.knrdreamhomes.erp.controller;

import com.knrdreamhomes.erp.config.SecurityUtils;
import com.knrdreamhomes.erp.model.Project;
import com.knrdreamhomes.erp.model.ProjectMilestone;
import com.knrdreamhomes.erp.model.ProjectStage;
import com.knrdreamhomes.erp.repository.ProjectMilestoneRepository;
import com.knrdreamhomes.erp.repository.ProjectStageRepository;
import com.knrdreamhomes.erp.repository.ProjectRiskRepository;
import com.knrdreamhomes.erp.model.ProjectRisk;
import com.knrdreamhomes.erp.service.ProjectService;
import com.knrdreamhomes.erp.service.RbacService;
import java.time.LocalDate;
import java.time.temporal.ChronoUnit;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.security.core.Authentication;

@RestController
@RequestMapping("/api/projects")
public class ProjectCompletionForecastController {
  private final ProjectService projects;
  private final ProjectStageRepository stages;
  private final ProjectMilestoneRepository milestones;
  private final ProjectRiskRepository risks;
  private final RbacService rbac;

  public ProjectCompletionForecastController(ProjectService projects,
      ProjectStageRepository stages, ProjectMilestoneRepository milestones,
      ProjectRiskRepository risks, RbacService rbac) {
    this.projects = projects;
    this.stages = stages;
    this.milestones = milestones;
    this.risks = risks;
    this.rbac = rbac;
  }

  @GetMapping("/{projectId}/completion-forecast")
  public Map<String, Object> forecast(@PathVariable String projectId, Authentication auth) {
    rbac.requirePermission(SecurityUtils.role(auth), "projects", "view");
    projects.requireProjectAccess(projectId, SecurityUtils.userId(auth), SecurityUtils.role(auth));
    Project project = projects.getById(projectId);
    List<ProjectStage> stageRows = stages.findByProjectIdOrderByStageNumberAsc(projectId);
    List<ProjectMilestone> milestoneRows = milestones.findByProjectIdOrderByTargetDateAscIdAsc(projectId);

    double progress = 0.0;
    String progressSource = "NO_PROGRESS_RECORDS";
    if (!stageRows.isEmpty()) {
      double plannedWeight = stageRows.stream().mapToDouble(s ->
          s.getPlannedQty() == null ? 0.0 : Math.max(0.0, s.getPlannedQty().doubleValue())).sum();
      if (plannedWeight > 0.0) {
        double weighted = stageRows.stream().mapToDouble(s ->
            (s.getPlannedQty() == null ? 0.0 : Math.max(0.0, s.getPlannedQty().doubleValue()))
                * Math.max(0, Math.min(100, s.getProgress()))).sum();
        progress = weighted / plannedWeight;
        progressSource = "PLANNED_QUANTITY_WEIGHTED_STAGE_PROGRESS";
      } else {
        progress = stageRows.stream().mapToInt(s -> Math.max(0, Math.min(100, s.getProgress())))
            .average().orElse(0.0);
        progressSource = "AVERAGE_STAGE_PROGRESS";
      }
    } else if (!milestoneRows.isEmpty()) {
      progress = milestoneRows.stream().mapToInt(m -> Math.max(0, Math.min(100,
          m.getProgress() == null ? 0 : m.getProgress()))).average().orElse(0.0);
      progressSource = "AVERAGE_MILESTONE_PROGRESS";
    }

    LocalDate today = LocalDate.now();
    LocalDate baselineFinish = project.getTargetDate();
    if (baselineFinish == null) {
      baselineFinish = stageRows.stream().map(ProjectStage::getPlannedFinish)
          .filter(java.util.Objects::nonNull).max(LocalDate::compareTo).orElse(null);
    }
    if (baselineFinish == null) {
      baselineFinish = milestoneRows.stream().map(ProjectMilestone::getTargetDate)
          .filter(java.util.Objects::nonNull).max(LocalDate::compareTo).orElse(null);
    }

    LocalDate forecastFinish = null;
    String method = "INSUFFICIENT_DATA";
    if (project.getCompletedOn() != null || progress >= 100.0) {
      forecastFinish = project.getCompletedOn() == null ? today : project.getCompletedOn();
      method = "RECORDED_COMPLETION";
    } else if (project.getStartDate() != null && !project.getStartDate().isAfter(today)
        && progress >= 5.0) {
      long elapsedDays = Math.max(1L, ChronoUnit.DAYS.between(project.getStartDate(), today));
      long projectedTotalDays = Math.max(elapsedDays,
          Math.round(elapsedDays / (progress / 100.0)));
      forecastFinish = project.getStartDate().plusDays(projectedTotalDays);
      method = "LINEAR_PROGRESS_RATE_EXTRAPOLATION";
    } else if (baselineFinish != null) {
      forecastFinish = baselineFinish;
      method = "BASELINE_TARGET_DATE_FALLBACK";
    }

    long overdueMilestones = milestoneRows.stream().filter(m ->
        m.getTargetDate() != null && m.getTargetDate().isBefore(today)
            && !"COMPLETED".equalsIgnoreCase(m.getStatus())).count();
    long completedMilestones = milestoneRows.stream()
        .filter(m -> "COMPLETED".equalsIgnoreCase(m.getStatus())
            || (m.getProgress() != null && m.getProgress() >= 100)).count();
    long delayDays = forecastFinish == null || baselineFinish == null
        ? 0L : ChronoUnit.DAYS.between(baselineFinish, forecastFinish);

    String confidence = stageRows.size() >= 5 && project.getStartDate() != null
        && progress >= 15.0 ? "MEDIUM" : "LOW";
    if (progress >= 100.0) confidence = "HIGH";

    Map<String, Object> result = new LinkedHashMap<>();
    result.put("projectId", projectId);
    result.put("projectName", project.getName());
    result.put("progressPercent", Math.round(progress * 10.0) / 10.0);
    result.put("progressSource", progressSource);
    result.put("stageCount", stageRows.size());
    result.put("milestoneCount", milestoneRows.size());
    result.put("completedMilestones", completedMilestones);
    result.put("overdueMilestones", overdueMilestones);
    result.put("baselineFinishDate", baselineFinish == null ? null : baselineFinish.toString());
    result.put("forecastFinishDate", forecastFinish == null ? null : forecastFinish.toString());
    result.put("projectedDelayDays", delayDays);
    result.put("forecastMethod", method);
    result.put("confidence", confidence);
    result.put("asOfDate", today.toString());
    List<ProjectRisk> activeRisks = risks.findByProjectIdOrderByUpdatedAtDesc(projectId).stream()
        .filter(r -> !"RESOLVED".equalsIgnoreCase(r.getStatus())
            && !"CLOSED".equalsIgnoreCase(r.getStatus())).toList();
    long overdueStages = stageRows.stream().filter(s ->
        s.getPlannedFinish() != null && s.getPlannedFinish().isBefore(today)
            && s.getProgress() < 100).count();
    int highestRecordedRisk = activeRisks.stream()
        .mapToInt(ProjectRisk::getRiskScore).max().orElse(0);
    int indicatorScore = 0;
    List<Map<String, Object>> indicators = new java.util.ArrayList<>();
    if (overdueMilestones > 0) {
      indicatorScore += Math.min(30, (int) overdueMilestones * 10);
      indicators.add(indicator("OVERDUE_MILESTONES", "Overdue milestones",
          overdueMilestones + " milestone(s) have passed their target date without completion.",
          "HIGH".equalsIgnoreCase(overdueMilestones >= 3 ? "HIGH" : "MEDIUM")));
    }
    if (overdueStages > 0) {
      indicatorScore += Math.min(25, (int) overdueStages * 8);
      indicators.add(indicator("OVERDUE_STAGES", "Overdue project stages",
          overdueStages + " stage(s) are past planned finish and below 100% progress.", overdueStages >= 3));
    }
    if (delayDays > 0) {
      indicatorScore += Math.min(30, (int) Math.min(30, delayDays));
      indicators.add(indicator("FORECAST_VARIANCE", "Forecast later than baseline",
          "The current completion estimate is " + delayDays + " day(s) later than the baseline date.", delayDays >= 14));
    }
    if (highestRecordedRisk >= 8) {
      indicatorScore += Math.min(25, highestRecordedRisk);
      indicators.add(indicator("RECORDED_RISK", "Open recorded project risks",
          activeRisks.size() + " active risk(s); highest likelihood × impact score is "
              + highestRecordedRisk + "/25.", highestRecordedRisk >= 15));
    }
    indicatorScore = Math.min(100, indicatorScore);
    String delayRiskLevel = indicatorScore >= 50 ? "HIGH"
        : indicatorScore >= 20 ? "MEDIUM"
        : (baselineFinish == null && milestoneRows.isEmpty() && stageRows.isEmpty()
            && activeRisks.isEmpty()) ? "INSUFFICIENT_DATA" : "LOW";
    result.put("delayRiskLevel", delayRiskLevel);
    result.put("delayRiskScore", indicatorScore);
    result.put("overdueStages", overdueStages);
    result.put("activeRecordedRisks", activeRisks.size());
    result.put("highestRecordedRiskScore", highestRecordedRisk);
    result.put("delayRiskIndicators", indicators);
    result.put("caveat", "Indicative planning estimate only. It assumes the observed progress rate continues and does not account for future resource, weather, approval or supply changes.");
    return result;
  }

  private Map<String, Object> indicator(String code, String title, String explanation,
      boolean highSeverity) {
    Map<String, Object> item = new LinkedHashMap<>();
    item.put("code", code);
    item.put("title", title);
    item.put("explanation", explanation);
    item.put("severity", highSeverity ? "HIGH" : "MEDIUM");
    return item;
  }
}
