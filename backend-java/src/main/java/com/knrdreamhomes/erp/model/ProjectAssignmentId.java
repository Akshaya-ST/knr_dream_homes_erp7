package com.knrdreamhomes.erp.model;

import java.io.Serializable;
import java.util.Objects;

public class ProjectAssignmentId implements Serializable {
  private String projectId;
  private String userId;

  public ProjectAssignmentId() {}

  public ProjectAssignmentId(String projectId, String userId) {
    this.projectId = projectId;
    this.userId = userId;
  }

  public String getProjectId() { return projectId; }
  public void setProjectId(String projectId) { this.projectId = projectId; }
  public String getUserId() { return userId; }
  public void setUserId(String userId) { this.userId = userId; }

  @Override
  public boolean equals(Object o) {
    if (this == o) return true;
    if (!(o instanceof ProjectAssignmentId that)) return false;
    return Objects.equals(projectId, that.projectId) && Objects.equals(userId, that.userId);
  }

  @Override
  public int hashCode() {
    return Objects.hash(projectId, userId);
  }
}
