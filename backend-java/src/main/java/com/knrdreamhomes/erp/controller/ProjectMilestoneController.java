package com.knrdreamhomes.erp.controller;

import java.time.LocalDate;
import java.util.*;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.Authentication;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.*;
import com.knrdreamhomes.erp.config.SecurityUtils;
import com.knrdreamhomes.erp.model.ProjectMilestone;
import com.knrdreamhomes.erp.repository.ProjectMilestoneRepository;
import com.knrdreamhomes.erp.service.ProjectService;
import com.knrdreamhomes.erp.service.ProjectActivityService;
import com.knrdreamhomes.erp.service.RbacService;

@RestController
@RequestMapping("/api/projects/{projectId}/milestones")
public class ProjectMilestoneController {
  private final ProjectMilestoneRepository milestones;
  private final ProjectService projects;
  private final ProjectActivityService activity;
  private final RbacService rbac;
  public ProjectMilestoneController(ProjectMilestoneRepository milestones,ProjectService projects,ProjectActivityService activity,RbacService rbac){
    this.milestones=milestones;this.projects=projects;this.activity=activity;this.rbac=rbac;
  }
  private void requireManager(String role){
    if(!rbac.isAtLeast(role,"projectManager")) throw new SecurityException("Only Project Managers can manage project milestones.");
  }
  @GetMapping
  public List<ProjectMilestone> list(@PathVariable String projectId,Authentication auth){
    rbac.requirePermission(SecurityUtils.role(auth),"projects","view");
    projects.requireProjectAccess(projectId,SecurityUtils.userId(auth),SecurityUtils.role(auth));
    projects.getById(projectId);
    return milestones.findByProjectIdOrderByTargetDateAscIdAsc(projectId);
  }
  @PostMapping
  @Transactional
  public ResponseEntity<ProjectMilestone> create(@PathVariable String projectId,@RequestBody Map<String,Object> body,Authentication auth){
    String actor=SecurityUtils.userId(auth),role=SecurityUtils.role(auth);requireManager(role);
    rbac.requirePermission(role,"projects","edit");
    projects.requireProjectAccess(projectId,actor,role);
    projects.getById(projectId);
    String title=Objects.toString(body.get("title"),"").trim();
    if(title.isEmpty()||title.length()>160) throw new IllegalArgumentException("Milestone title must contain 1 to 160 characters.");
    String description=Objects.toString(body.get("description"),"").trim();
    if(description.length()>1000) throw new IllegalArgumentException("Milestone description must be 1000 characters or fewer.");
    LocalDate target=parseDate(body.get("targetDate"));
    int progress=body.get("progress")==null?0:Integer.parseInt(body.get("progress").toString());
    if(progress<0||progress>100) throw new IllegalArgumentException("Milestone progress must be between 0 and 100.");
    ProjectMilestone m=new ProjectMilestone();m.setProjectId(projectId);m.setTitle(title);m.setDescription(description.isEmpty()?null:description);
    m.setTargetDate(target);m.setProgress(progress);m.setStatus(progress==100?"COMPLETED":progress>0?"IN_PROGRESS":"OPEN");m.setCompletedDate(progress==100?LocalDate.now():null);m.setCreatedBy(actor);
    ProjectMilestone saved=milestones.save(m);
    activity.record(projectId,actor,"MILESTONE_CREATED","Milestone created: "+title,"Target date: "+target+".");
    return ResponseEntity.status(HttpStatus.CREATED).body(saved);
  }
  @PutMapping("/{milestoneId}")
  @Transactional
  public ProjectMilestone update(@PathVariable String projectId,@PathVariable Long milestoneId,@RequestBody Map<String,Object> body,Authentication auth){
    String actor=SecurityUtils.userId(auth),role=SecurityUtils.role(auth);requireManager(role);
    rbac.requirePermission(role,"projects","edit");
    projects.requireProjectAccess(projectId,actor,role);
    projects.getById(projectId);
    ProjectMilestone m=milestones.findById(milestoneId).filter(x->projectId.equals(x.getProjectId())).orElseThrow(()->new NoSuchElementException("Milestone not found."));
    if(body.containsKey("title")){String title=Objects.toString(body.get("title"),"").trim();if(title.isEmpty()||title.length()>160)throw new IllegalArgumentException("Milestone title must contain 1 to 160 characters.");m.setTitle(title);}
    if(body.containsKey("description")){String d=Objects.toString(body.get("description"),"").trim();if(d.length()>1000)throw new IllegalArgumentException("Description must be 1000 characters or fewer.");m.setDescription(d.isEmpty()?null:d);}
    if(body.containsKey("targetDate"))m.setTargetDate(parseDate(body.get("targetDate")));
    if(body.containsKey("progress")){int p=Integer.parseInt(body.get("progress").toString());if(p<0||p>100)throw new IllegalArgumentException("Progress must be between 0 and 100.");m.setProgress(p);m.setStatus(p==100?"COMPLETED":p>0?"IN_PROGRESS":"OPEN");}
    if(body.containsKey("status")){String s=Objects.toString(body.get("status"),"").toUpperCase(Locale.ROOT);if(!Set.of("OPEN","IN_PROGRESS","COMPLETED").contains(s))throw new IllegalArgumentException("Status must be OPEN, IN_PROGRESS, or COMPLETED.");m.setStatus(s);}
    if(m.getProgress()==100)m.setStatus("COMPLETED");
    if("COMPLETED".equals(m.getStatus())){m.setProgress(100);if(m.getCompletedDate()==null)m.setCompletedDate(LocalDate.now());}
    else m.setCompletedDate(null);
    ProjectMilestone saved=milestones.save(m);
    activity.record(projectId,actor,"MILESTONE_UPDATED","Milestone updated: "+saved.getTitle(),"Status: "+saved.getStatus()+", progress: "+saved.getProgress()+"%.");
    return saved;
  }
  @DeleteMapping("/{milestoneId}")
  @Transactional
  public ResponseEntity<Void> delete(@PathVariable String projectId,@PathVariable Long milestoneId,Authentication auth){
    String actor=SecurityUtils.userId(auth),role=SecurityUtils.role(auth);requireManager(role);
    rbac.requirePermission(role,"projects","edit");
    projects.requireProjectAccess(projectId,actor,role);
    projects.getById(projectId);
    ProjectMilestone m=milestones.findById(milestoneId).filter(x->projectId.equals(x.getProjectId())).orElseThrow(()->new NoSuchElementException("Milestone not found."));
    milestones.delete(m);activity.record(projectId,actor,"MILESTONE_DELETED","Milestone deleted: "+m.getTitle(),"The project milestone was removed.");
    return ResponseEntity.noContent().build();
  }
  private LocalDate parseDate(Object value){
    if(value==null||value.toString().isBlank())return null;
    return LocalDate.parse(value.toString());
  }
}