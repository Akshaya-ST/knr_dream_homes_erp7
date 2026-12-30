package com.knrdreamhomes.erp.controller;

import com.knrdreamhomes.erp.config.SecurityUtils;
import com.knrdreamhomes.erp.model.Project;
import com.knrdreamhomes.erp.model.ProjectMilestone;
import com.knrdreamhomes.erp.model.ProjectStage;
import com.knrdreamhomes.erp.repository.ProjectMilestoneRepository;
import com.knrdreamhomes.erp.repository.ProjectStageRepository;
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
  private final RbacService rbac;

  public ProjectCompletionForecastController(ProjectService projects,
      ProjectStageRepository stages, ProjectMilestoneRepository milestones, RbacService rbac) {
    this.projects = projects;
    this.stages = stages;
    this.milestones = milestones;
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
    result.put("caveat", "Indicative planning estimate only. It assumes the observed progress rate continues and does not account for future resource, weather, approval or supply changes.");
    return result;
  }
}
