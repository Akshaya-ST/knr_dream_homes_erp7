package com.knrdreamhomes.erp.controller;

import java.util.*;
import java.util.stream.Collectors;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.Authentication;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.*;
import com.knrdreamhomes.erp.config.SecurityUtils;
import com.knrdreamhomes.erp.model.TaskDependency;
import com.knrdreamhomes.erp.model.TaskItem;
import com.knrdreamhomes.erp.repository.TaskDependencyRepository;
import com.knrdreamhomes.erp.repository.TaskRepository;
import com.knrdreamhomes.erp.service.ProjectService;
import com.knrdreamhomes.erp.service.RbacService;

@RestController
public class TaskDependencyController {
  private final TaskDependencyRepository dependencies;
  private final TaskRepository tasks;
  private final ProjectService projects;
  private final RbacService rbac;
  public TaskDependencyController(TaskDependencyRepository dependencies, TaskRepository tasks, ProjectService projects, RbacService rbac) {
    this.dependencies=dependencies; this.tasks=tasks; this.projects=projects; this.rbac=rbac;
  }
  private TaskItem task(Integer id) { return tasks.findById(id).orElseThrow(()->new NoSuchElementException("Task not found: "+id)); }
  private void access(TaskItem task, String actor, String role) {
    if(task.getProjectId()==null || task.getProjectId().isBlank()) throw new IllegalArgumentException("Task must be linked to a project.");
    projects.requireProjectAccess(task.getProjectId(),actor,role);
    if(!rbac.isAtLeast(role,"projectManager") && !Objects.equals(actor,task.getAssignedTo())) throw new SecurityException("You are not assigned to this task.");
  }
  private boolean complete(TaskItem t) { return t.isDone() && "APPROVED".equals(t.getApprovalStatus()); }
  private boolean reaches(Integer from, Integer target, Set<Integer> visited) {
    if(Objects.equals(from,target)) return true;
    if(!visited.add(from)) return false;
    for(TaskDependency edge:dependencies.findByTaskIdOrderByCreatedAtAsc(from))
      if(reaches(edge.getDependsOnTaskId(),target,visited)) return true;
    return false;
  }
  @GetMapping("/api/tasks/{taskId}/dependencies")
  public Map<String,Object> list(@PathVariable Integer taskId, Authentication auth) {
    TaskItem task=task(taskId); String actor=SecurityUtils.userId(auth), role=SecurityUtils.role(auth); access(task,actor,role);
    List<Map<String,Object>> items=dependencies.findByTaskIdOrderByCreatedAtAsc(taskId).stream().map(d->{
      TaskItem prerequisite=task(d.getDependsOnTaskId());
      Map<String,Object> m=new LinkedHashMap<>(); m.put("id",d.getId()); m.put("taskId",d.getTaskId());
      m.put("dependsOnTaskId",prerequisite.getId()); m.put("dependsOnTitle",prerequisite.getTitle());
      m.put("done",complete(prerequisite)); m.put("approvalStatus",prerequisite.getApprovalStatus());
      m.put("blocked",!complete(prerequisite)); m.put("createdAt",d.getCreatedAt()); return m;
    }).toList();
    return Map.of("items",items,"blocked",items.stream().anyMatch(x->Boolean.TRUE.equals(x.get("blocked"))));
  }
  @PostMapping("/api/tasks/{taskId}/dependencies")
  @Transactional
  public ResponseEntity<?> add(@PathVariable Integer taskId,@RequestBody Map<String,Object> body,Authentication auth) {
    String actor=SecurityUtils.userId(auth), role=SecurityUtils.role(auth);
    if(!rbac.isAtLeast(role,"projectManager")) throw new SecurityException("Only Project Managers can manage task dependencies.");
    TaskItem target=task(taskId); access(target,actor,role);
    Object raw=body.get("dependsOnTaskId"); if(raw==null) throw new IllegalArgumentException("dependsOnTaskId is required.");
    Integer prerequisiteId=Integer.valueOf(raw.toString()); TaskItem prerequisite=task(prerequisiteId);
    access(prerequisite,actor,role);
    if(taskId.equals(prerequisiteId)) throw new IllegalArgumentException("A task cannot depend on itself.");
    if(!Objects.equals(target.getProjectId(),prerequisite.getProjectId())) throw new IllegalArgumentException("Dependencies must belong to the same project.");
    if(dependencies.existsByTaskIdAndDependsOnTaskId(taskId,prerequisiteId)) throw new IllegalArgumentException("This dependency already exists.");
    if(reaches(prerequisiteId,taskId,new HashSet<>())) throw new IllegalArgumentException("This dependency would create a circular task dependency.");
    TaskDependency d=new TaskDependency(); d.setTaskId(taskId); d.setDependsOnTaskId(prerequisiteId); d.setCreatedBy(actor);
    TaskDependency saved=dependencies.save(d);
    return ResponseEntity.status(HttpStatus.CREATED).body(Map.of("id",saved.getId(),"taskId",taskId,"dependsOnTaskId",prerequisiteId,"dependsOnTitle",prerequisite.getTitle(),"done",complete(prerequisite),"blocked",!complete(prerequisite)));
  }
  @DeleteMapping("/api/tasks/{taskId}/dependencies/{dependencyId}")
  @Transactional
  public ResponseEntity<?> remove(@PathVariable Integer taskId,@PathVariable Long dependencyId,Authentication auth) {
    TaskItem target=task(taskId); String actor=SecurityUtils.userId(auth),role=SecurityUtils.role(auth);
    if(!rbac.isAtLeast(role,"projectManager")) throw new SecurityException("Only Project Managers can manage task dependencies.");
    access(target,actor,role);
    TaskDependency d=dependencies.findById(dependencyId).orElseThrow(()->new NoSuchElementException("Dependency not found."));
    if(!d.getTaskId().equals(taskId)) throw new NoSuchElementException("Dependency not found for this task.");
    dependencies.delete(d); return ResponseEntity.noContent().build();
  }
  @GetMapping("/api/projects/{projectId}/dependencies")
  public Map<String,Object> projectDependencies(@PathVariable String projectId,Authentication auth) {
    String actor=SecurityUtils.userId(auth), role=SecurityUtils.role(auth);
    if(!rbac.isAtLeast(role,"projectManager")) throw new SecurityException("Only Project Managers can view the project dependency overview.");
    projects.requireProjectAccess(projectId,actor,role);
    List<TaskItem> projectTasks=tasks.findAll().stream().filter(t->projectId.equals(t.getProjectId())).toList();
    Set<Integer> ids=projectTasks.stream().map(TaskItem::getId).collect(Collectors.toSet());
    List<Map<String,Object>> edges=projectTasks.stream()
      .flatMap(t -> dependencies.findByTaskIdOrderByCreatedAtAsc(t.getId()).stream()
        .filter(d -> ids.contains(d.getDependsOnTaskId()))
        .map(d -> {
          TaskItem prerequisite=task(d.getDependsOnTaskId());
          Map<String,Object> edge=new LinkedHashMap<>();
          edge.put("taskId",t.getId()); edge.put("taskTitle",t.getTitle());
          edge.put("dependsOnTaskId",prerequisite.getId()); edge.put("dependsOnTitle",prerequisite.getTitle());
          edge.put("blocked",!complete(prerequisite)); return edge;
        }))
      .toList();
    long blockedCount=edges.stream().filter(e -> Boolean.TRUE.equals(e.get("blocked")))
      .map(e -> e.get("taskId")).distinct().count();
    return Map.of("items",edges,"blockedTaskCount",blockedCount);
  }
}
