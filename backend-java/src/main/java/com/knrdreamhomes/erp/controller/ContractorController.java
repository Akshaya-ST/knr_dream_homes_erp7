package com.knrdreamhomes.erp.controller;

import com.knrdreamhomes.erp.config.SecurityUtils;
import com.knrdreamhomes.erp.model.Contractor;
import com.knrdreamhomes.erp.model.ProjectContractorAssignment;
import com.knrdreamhomes.erp.repository.ContractorRepository;
import com.knrdreamhomes.erp.repository.ProjectContractorAssignmentRepository;
import com.knrdreamhomes.erp.service.ProjectService;
import com.knrdreamhomes.erp.service.RbacService;
import java.math.BigDecimal;
import java.util.List;
import java.util.Map;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.*;

@RestController
@RequestMapping("/api")
public class ContractorController {
  private final ContractorRepository contractors;
  private final ProjectContractorAssignmentRepository assignments;
  private final ProjectService projects;
  private final RbacService rbac;

  public ContractorController(ContractorRepository contractors,
      ProjectContractorAssignmentRepository assignments, ProjectService projects, RbacService rbac) {
    this.contractors = contractors; this.assignments = assignments; this.projects = projects; this.rbac = rbac;
  }

  @GetMapping("/contractors")
  public List<Contractor> listContractors(Authentication auth) {
    rbac.requirePermission(SecurityUtils.role(auth), "projects", "view");
    return contractors.findAllByOrderByCompanyNameAsc();
  }

  @PostMapping("/contractors")
  public ResponseEntity<Contractor> createContractor(@RequestBody Contractor input, Authentication auth) {
    rbac.requirePermission(SecurityUtils.role(auth), "projects", "edit");
    if (input.getCompanyName() == null || input.getCompanyName().isBlank()
        || input.getCompanyName().length() > 160) {
      throw new IllegalArgumentException("Company name is required and must be 160 characters or fewer.");
    }
    if (input.getEmail() != null && input.getEmail().length() > 160) throw new IllegalArgumentException("Email is too long.");
    if (input.getPhone() != null && input.getPhone().length() > 30) throw new IllegalArgumentException("Phone is too long.");
    input.setId(null); input.setCreatedBy(SecurityUtils.userId(auth)); input.setStatus("ACTIVE");
    return ResponseEntity.status(HttpStatus.CREATED).body(contractors.save(input));
  }

  @PatchMapping("/contractors/{id}/status")
  public Contractor updateContractorStatus(@PathVariable Long id, @RequestBody Map<String,String> body,
      Authentication auth) {
    rbac.requirePermission(SecurityUtils.role(auth), "projects", "edit");
    Contractor item = contractors.findById(id).orElseThrow(() -> new java.util.NoSuchElementException("Contractor not found."));
    String status = body.get("status");
    if (status == null || !List.of("ACTIVE", "INACTIVE", "BLOCKED").contains(status)) throw new IllegalArgumentException("Invalid contractor status.");
    item.setStatus(status); return contractors.save(item);
  }

  @GetMapping("/projects/{projectId}/contractors")
  public List<ProjectContractorAssignment> listAssignments(@PathVariable String projectId, Authentication auth) {
    rbac.requirePermission(SecurityUtils.role(auth), "projects", "view");
    projects.requireProjectAccess(projectId, SecurityUtils.userId(auth), SecurityUtils.role(auth));
    return assignments.findByProjectIdOrderByCreatedAtDesc(projectId);
  }

  @PostMapping("/projects/{projectId}/contractors")
  public ResponseEntity<ProjectContractorAssignment> assignContractor(@PathVariable String projectId,
      @RequestBody ProjectContractorAssignment input, Authentication auth) {
    rbac.requirePermission(SecurityUtils.role(auth), "projects", "edit");
    projects.requireProjectAccess(projectId, SecurityUtils.userId(auth), SecurityUtils.role(auth));
    if (input.getContractorId() == null) throw new IllegalArgumentException("Select an existing contractor.");
    Contractor selected = contractors.findById(input.getContractorId())
        .orElseThrow(() -> new IllegalArgumentException("Select an existing contractor."));
    if (!"ACTIVE".equals(selected.getStatus())) throw new IllegalArgumentException("Only active contractors can be assigned.");
    if (input.getWorkScope() == null || input.getWorkScope().isBlank() || input.getWorkScope().length() > 500)
      throw new IllegalArgumentException("Work scope is required and must be 500 characters or fewer.");
    if (input.getAgreedAmount() != null && input.getAgreedAmount().compareTo(BigDecimal.ZERO) < 0)
      throw new IllegalArgumentException("Agreed amount cannot be negative.");
    if (input.getStartDate() != null && input.getEndDate() != null && input.getEndDate().isBefore(input.getStartDate()))
      throw new IllegalArgumentException("End date cannot be before start date.");
    if (assignments.existsByProjectIdAndContractorIdAndStatusIn(projectId, input.getContractorId(), List.of("PLANNED", "ACTIVE", "ON_HOLD")) )
      throw new IllegalArgumentException("This contractor already has an active assignment on the project.");
    input.setId(null); input.setProjectId(projectId); input.setAssignedBy(SecurityUtils.userId(auth));
    if (input.getAgreedAmount() == null) input.setAgreedAmount(BigDecimal.ZERO);
    input.setStatus("PLANNED");
    return ResponseEntity.status(HttpStatus.CREATED).body(assignments.save(input));
  }

  @PatchMapping("/projects/{projectId}/contractors/{assignmentId}/status")
  public ProjectContractorAssignment updateAssignmentStatus(@PathVariable String projectId,
      @PathVariable Long assignmentId, @RequestBody Map<String,String> body, Authentication auth) {
    rbac.requirePermission(SecurityUtils.role(auth), "projects", "edit");
    projects.requireProjectAccess(projectId, SecurityUtils.userId(auth), SecurityUtils.role(auth));
    ProjectContractorAssignment item = assignments.findById(assignmentId)
        .filter(a -> projectId.equals(a.getProjectId()))
        .orElseThrow(() -> new java.util.NoSuchElementException("Project contractor assignment not found."));
    String status = body.get("status");
    if (status == null || !List.of("PLANNED", "ACTIVE", "COMPLETED", "ON_HOLD", "CANCELLED").contains(status))
      throw new IllegalArgumentException("Invalid assignment status.");
    item.setStatus(status); return assignments.save(item);
  }
}
