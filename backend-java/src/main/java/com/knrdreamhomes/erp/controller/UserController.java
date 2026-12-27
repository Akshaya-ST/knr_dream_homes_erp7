package com.knrdreamhomes.erp.controller;

import com.knrdreamhomes.erp.config.SecurityUtils;
import com.knrdreamhomes.erp.model.User;
import com.knrdreamhomes.erp.service.RbacService;
import com.knrdreamhomes.erp.service.UserService;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PatchMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;
import java.util.Map;

@RestController
@RequestMapping("/api/users")
public class UserController {

  private final UserService userService;
  private final RbacService rbac;

  public UserController(UserService userService, RbacService rbac) {
    this.userService = userService;
    this.rbac = rbac;
  }

  @GetMapping
  public List<User> listAll(Authentication auth) {
    rbac.requirePermission(SecurityUtils.role(auth), "users", "view");
    return userService.listAll();
  }

  @GetMapping("/active")
  public List<User> listActive(Authentication auth) {
    rbac.requirePermission(SecurityUtils.role(auth), "users", "view");
    return userService.listActive();
  }

  @GetMapping("/{id}")
  public User getById(@PathVariable String id, Authentication auth) {
    String actorId = SecurityUtils.userId(auth);
    if (!actorId.equals(id)) {
      rbac.requirePermission(SecurityUtils.role(auth), "users", "view");
    }
    return userService.getById(id);
  }

  @PostMapping
  public ResponseEntity<User> create(@RequestBody Map<String, Object> body, Authentication auth) {
    String actorRole = SecurityUtils.role(auth);
    rbac.requirePermission(actorRole, "users", "create");
    String requestedRole = asString(body.get("role"));
    if (requestedRole == null || requestedRole.isBlank()) {
      requestedRole = "employee";
    }
    rbac.requireRoleAssignmentAllowed(actorRole, requestedRole.trim());
    User req = new User();
    req.setFullName(asString(body.get("fullName")));
    req.setUsername(asString(body.get("username")));
    req.setEmail(asString(body.get("email")));
    req.setMobile(asString(body.get("mobile")));
    req.setDepartment(asString(body.get("department")));
    req.setDesignation(asString(body.get("designation")));
    req.setRole(asString(body.get("role")));
    req.setEmployeeCode(asString(body.get("employeeCode")));
    String password = asString(body.get("password"));
    User created = userService.createUser(req, password, SecurityUtils.userId(auth));
    return ResponseEntity.status(HttpStatus.CREATED).body(created);
  }

  @PutMapping("/{id}")
  public User updateProfile(@PathVariable String id, @RequestBody User patch, Authentication auth) {
    String actorId = SecurityUtils.userId(auth);
    if (!actorId.equals(id)) {
      rbac.requirePermission(SecurityUtils.role(auth), "users", "edit");
    }
    return userService.updateProfile(id, patch, actorId);
  }

  @PatchMapping("/{id}/password")
  public ResponseEntity<Void> changeOwnPassword(
      @PathVariable String id,
      @RequestBody Map<String, String> body,
      Authentication auth) {
    String actorId = SecurityUtils.userId(auth);
    if (!actorId.equals(id)) {
      throw new SecurityException("You can only change your own password");
    }
    userService.changeOwnPassword(id, body.get("currentPassword"), body.get("newPassword"));
    return ResponseEntity.noContent().build();
  }

  @PatchMapping("/{id}/role")
  public User updateRole(
      @PathVariable String id,
      @RequestBody Map<String, String> body,
      Authentication auth) {
    String actorId = SecurityUtils.userId(auth);
    String actorRole = SecurityUtils.role(auth);
    rbac.requirePermission(actorRole, "users", "edit");
    String newRole = body.get("role");
    if (newRole == null || newRole.isBlank()) {
      throw new IllegalArgumentException("role is required");
    }
    User target = userService.getById(id);
    rbac.requireRoleChangeAllowed(actorId, id, actorRole, target.getRole(), newRole.trim());
    return userService.updateRole(id, newRole.trim(), actorId);
  }

  @GetMapping("/{id}/permissions")
  public Map<String, Object> getEffectivePermissions(
      @PathVariable String id, Authentication auth) {
    rbac.requirePermission(SecurityUtils.role(auth), "users", "view");
    User target = userService.getById(id);
    return Map.of(
        "userId", target.getId(),
        "role", target.getRole(),
        "permissions", rbac.permissionsFor(target.getRole()));
  }

  @PatchMapping("/{id}/active")
  public User setActive(
      @PathVariable String id,
      @RequestBody Map<String, Boolean> body,
      Authentication auth) {
    rbac.requirePermission(SecurityUtils.role(auth), "users", "edit");
    Boolean active = body.get("active");
    if (active == null) {
      throw new IllegalArgumentException("active flag is required");
    }
    return userService.setActive(id, active, SecurityUtils.userId(auth));
  }

  private String asString(Object value) {
    return value == null ? null : value.toString();
  }
}
