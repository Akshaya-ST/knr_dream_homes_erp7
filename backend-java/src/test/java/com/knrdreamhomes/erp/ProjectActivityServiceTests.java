package com.knrdreamhomes.erp;

import com.knrdreamhomes.erp.model.ProjectActivity;
import com.knrdreamhomes.erp.model.User;
import com.knrdreamhomes.erp.repository.ProjectActivityRepository;
import com.knrdreamhomes.erp.repository.UserRepository;
import com.knrdreamhomes.erp.service.ProjectActivityService;
import org.junit.jupiter.api.Test;
import org.mockito.ArgumentCaptor;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.Mockito.*;

class ProjectActivityServiceTests {

  @Test
  void recordsAuthenticatedActorIdentityAndEvent() {
    ProjectActivityRepository activities = mock(ProjectActivityRepository.class);
    UserRepository users = mock(UserRepository.class);
    User actor = new User();
    actor.setId("USR-123");
    actor.setFullName("Site Engineer");
    actor.setRole("siteEngineer");
    when(users.findById("USR-123")).thenReturn(java.util.Optional.of(actor));

    ProjectActivityService service = new ProjectActivityService(activities, users);
    service.record("PRJ-100", "USR-123", "STAGE_UPDATED",
        "Stage updated", "Progress changed.");

    ArgumentCaptor<ProjectActivity> captor = ArgumentCaptor.forClass(ProjectActivity.class);
    verify(activities).save(captor.capture());
    ProjectActivity saved = captor.getValue();
    assertEquals("PRJ-100", saved.getProjectId());
    assertEquals("USR-123", saved.getActorId());
    assertEquals("Site Engineer", saved.getActorName());
    assertEquals("siteEngineer", saved.getActorRole());
    assertEquals("STAGE_UPDATED", saved.getEventType());
    assertEquals("Stage updated", saved.getTitle());
    assertEquals("Progress changed.", saved.getDetail());
  }

  @Test
  void recordsSystemEventWhenActorIsNotAvailable() {
    ProjectActivityRepository activities = mock(ProjectActivityRepository.class);
    UserRepository users = mock(UserRepository.class);
    ProjectActivityService service = new ProjectActivityService(activities, users);

    service.record("PRJ-100", null, "PROJECT_CREATED", "Project created", "Created.");

    ArgumentCaptor<ProjectActivity> captor = ArgumentCaptor.forClass(ProjectActivity.class);
    verify(activities).save(captor.capture());
    assertEquals("System", captor.getValue().getActorName());
    assertEquals("system", captor.getValue().getActorRole());
    verifyNoInteractions(users);
  }

  @Test
  void returnsProjectScopedLatestActivity() {
    ProjectActivityRepository activities = mock(ProjectActivityRepository.class);
    UserRepository users = mock(UserRepository.class);
    ProjectActivityService service = new ProjectActivityService(activities, users);

    service.listForProject("PRJ-100");

    verify(activities).findTop200ByProjectIdOrderByCreatedAtDesc("PRJ-100");
  }
}
