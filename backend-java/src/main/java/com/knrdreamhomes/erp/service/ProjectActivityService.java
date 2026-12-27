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
    activity.setActorId(actorId);
    activity.setActorName(actor == null ? "System" : actor.getFullName());
    activity.setActorRole(actor == null ? "system" : actor.getRole());
    activity.setEventType(eventType);
    activity.setTitle(title);
    activity.setDetail(detail);
    activities.save(activity);
  }

  public java.util.List<ProjectActivity> listForProject(String projectId) {
    return activities.findTop200ByProjectIdOrderByCreatedAtDesc(projectId);
  }
}
