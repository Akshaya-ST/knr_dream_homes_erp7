package com.knrdreamhomes.erp.service;

import com.knrdreamhomes.erp.model.ProjectActivity;
import com.knrdreamhomes.erp.model.User;
import com.knrdreamhomes.erp.repository.ProjectActivityRepository;
import com.knrdreamhomes.erp.repository.UserRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
public class ProjectActivityService {
  private final ProjectActivityRepository activities;
  private final UserRepository users;

  public ProjectActivityService(ProjectActivityRepository activities, UserRepository users) {
    this.activities = activities;
    this.users = users;
  }

  @Transactional
  public void record(String projectId, String actorId, String eventType,
      String title, String detail) {
    User actor = actorId == null ? null : users.findById(actorId).orElse(null);
    ProjectActivity activity = new ProjectActivity();
    activity.setProjectId(projectId);
    activity.setActorId(actor == null ? null : actorId);
    activity.setActorName(limit(actor == null ? "System" : actor.getFullName(), 120));
    activity.setActorRole(limit(actor == null ? "system" : actor.getRole(), 40));
    activity.setEventType(limit(eventType, 50));
    activity.setTitle(limit(title, 160));
    activity.setDetail(limit(detail, 1000));
    activities.save(activity);
  }

  private String limit(String value, int maxLength) {
    if (value == null || value.isBlank()) return "";
    String trimmed = value.trim();
    return trimmed.length() <= maxLength ? trimmed : trimmed.substring(0, maxLength);
  }

  public java.util.List<ProjectActivity> listForProject(String projectId) {
    return activities.findTop200ByProjectIdOrderByCreatedAtDesc(projectId);
  }
}
