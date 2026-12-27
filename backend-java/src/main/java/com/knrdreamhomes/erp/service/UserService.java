package com.knrdreamhomes.erp.service;

import com.knrdreamhomes.erp.model.User;
import com.knrdreamhomes.erp.repository.UserRepository;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;
import java.util.NoSuchElementException;
import java.util.UUID;

@Service
public class UserService {

  private final UserRepository users;
  private final PasswordEncoder encoder;
  private final AuditService audit;

  public UserService(
      UserRepository users,
      PasswordEncoder encoder,
      AuditService audit) {
    this.users = users;
    this.encoder = encoder;
    this.audit = audit;
  }

  public List<User> listAll() {
    return users.findAll();
  }

  public List<User> listActive() {
    return users.findByActiveTrueOrderByFullNameAsc();
  }

  public User getById(String id) {
    return users.findById(id)
        .orElseThrow(() -> new NoSuchElementException("User not found: " + id));
  }

  @Transactional
  public User createUser(User request, String rawPassword, String actorId) {
    if (request.getUsername() == null || request.getUsername().isBlank()) {
      throw new IllegalArgumentException("username is required");
    }
    if (request.getEmail() == null || request.getEmail().isBlank()) {
      throw new IllegalArgumentException("email is required");
    }
    if (request.getFullName() == null || request.getFullName().isBlank()) {
      throw new IllegalArgumentException("fullName is required");
    }
    if (rawPassword == null || rawPassword.length() < 6) {
      throw new IllegalArgumentException("password must be at least 6 characters");
    }
    if (users.existsByUsernameIgnoreCase(request.getUsername().trim())) {
      throw new IllegalArgumentException("Username already exists");
    }
    if (users.existsByEmailIgnoreCase(request.getEmail().trim())) {
      throw new IllegalArgumentException("Email already exists");
    }

    User user = new User();
    String suffix = UUID.randomUUID().toString().replace("-", "").substring(0, 6).toUpperCase();
    user.setId(request.getId() != null && !request.getId().isBlank() ? request.getId() : "USR-" + suffix);
    user.setEmployeeCode(
        request.getEmployeeCode() != null && !request.getEmployeeCode().isBlank()
            ? request.getEmployeeCode().trim()
            : "EMP-" + suffix);
    user.setFullName(request.getFullName().trim());
    user.setEmail(request.getEmail().trim().toLowerCase());
    user.setMobile(request.getMobile());
    user.setDepartment(request.getDepartment());
    user.setDesignation(
        request.getDesignation() != null && !request.getDesignation().isBlank()
            ? request.getDesignation().trim()
            : "Staff");
    user.setUsername(request.getUsername().trim());
    user.setPasswordHash(encoder.encode(rawPassword));
    user.setRole(request.getRole() != null && !request.getRole().isBlank() ? request.getRole().trim() : "employee");
    user.setActive(true);
    user.setMfaEnabled(request.isMfaEnabled());
    user.setApprovalValueLimit(request.getApprovalValueLimit());
    user.setAssignedProjectIds(request.getAssignedProjectIds() != null ? request.getAssignedProjectIds() : new String[0]);
    user.setCreatedBy(actorId);

    User saved = users.save(user);
    audit.log(actorId, actorId, "userCreated", "Created user " + saved.getUsername() + " (" + saved.getRole() + ")");
    return saved;
  }

  @Transactional
  public User updateProfile(String id, User patch, String actorId) {
    User existing = getById(id);
    if (patch.getFullName() != null && !patch.getFullName().isBlank()) {
      existing.setFullName(patch.getFullName().trim());
    }
    if (patch.getMobile() != null) {
      existing.setMobile(patch.getMobile());
    }
    if (patch.getDepartment() != null) {
      existing.setDepartment(patch.getDepartment());
    }
    if (patch.getDesignation() != null && !patch.getDesignation().isBlank()) {
      existing.setDesignation(patch.getDesignation().trim());
    }
    if (patch.getHomeAddress() != null) {
      existing.setHomeAddress(patch.getHomeAddress());
    }
    if (patch.getEmergencyContactNumber() != null) {
      existing.setEmergencyContactNumber(patch.getEmergencyContactNumber());
    }
    if (patch.getEmergencyContactAddress() != null) {
      existing.setEmergencyContactAddress(patch.getEmergencyContactAddress());
    }
    if (patch.getSocialMediaLinks() != null) {
      existing.setSocialMediaLinks(patch.getSocialMediaLinks());
    }
    if (patch.getProfileImageUrl() != null) {
      existing.setProfileImageUrl(patch.getProfileImageUrl());
    }
    if (patch.getDateOfBirth() != null) {
      existing.setDateOfBirth(patch.getDateOfBirth());
    }
    User saved = users.save(existing);
    audit.log(actorId, actorId, "profileUpdated", "Updated profile for " + saved.getUsername());
    return saved;
  }

  @Transactional
  public void changeOwnPassword(String id, String currentPassword, String newPassword) {
    User existing = getById(id);
    if (currentPassword == null || currentPassword.isBlank()
        || !encoder.matches(currentPassword, existing.getPasswordHash())) {
      throw new SecurityException("Current password is incorrect");
    }
    if (newPassword == null || newPassword.length() < 8
        || newPassword.length() > 128
        || newPassword.chars().noneMatch(Character::isLetter)
        || newPassword.chars().noneMatch(Character::isDigit)) {
      throw new IllegalArgumentException("New password must be 8-128 characters and contain letters and numbers");
    }
    if (encoder.matches(newPassword, existing.getPasswordHash())) {
      throw new IllegalArgumentException("New password must be different from the current password");
    }
    existing.setPasswordHash(encoder.encode(newPassword));
    users.save(existing);
    audit.log(id, id, "passwordChanged", "Changed account password");
  }

  @Transactional
  public User updateRole(String id, String role, String actorId) {
    User existing = getById(id);
    String previousRole = existing.getRole();
    existing.setRole(role);
    User saved = users.save(existing);
    audit.log(actorId, actorId, "userRoleUpdated",
        "Changed role for " + saved.getUsername() + " from " + previousRole + " to " + role);
    return saved;
  }

  @Transactional
  public User setActive(String id, boolean active, String actorId) {
    User existing = getById(id);
    existing.setActive(active);
    User saved = users.save(existing);
    audit.log(actorId, actorId, "userUpdated", (active ? "Activated " : "Deactivated ") + saved.getUsername());
    return saved;
  }
}
