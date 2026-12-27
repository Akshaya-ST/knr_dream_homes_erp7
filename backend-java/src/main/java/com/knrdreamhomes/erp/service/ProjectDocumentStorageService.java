package com.knrdreamhomes.erp.service;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.core.io.FileSystemResource;
import org.springframework.core.io.Resource;
import org.springframework.stereotype.Service;
import org.springframework.web.multipart.MultipartFile;

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.Paths;
import java.util.Locale;
import java.util.Set;
import java.util.UUID;

@Service
public class ProjectDocumentStorageService {
  private static final Set<String> ALLOWED_EXTENSIONS =
      Set.of("pdf", "png", "jpg", "jpeg", "docx", "xlsx");

  private final Path root;

  public ProjectDocumentStorageService(@Value("${knr.upload.dir:./uploads}") String directory) {
    this.root = Paths.get(directory).toAbsolutePath().normalize();
  }

  public StoredDocument store(String projectId, MultipartFile file) throws IOException {
    validateProjectId(projectId);
    if (file == null || file.isEmpty()) {
      throw new IllegalArgumentException("Choose a non-empty document.");
    }
    if (file.getSize() > 20L * 1024L * 1024L) {
      throw new IllegalArgumentException("Documents must be 20 MB or smaller.");
    }
    String original = file.getOriginalFilename() == null ? "document" : file.getOriginalFilename();
    String safeName = Paths.get(original.replace('\\', '/')).getFileName().toString();
    int dot = safeName.lastIndexOf('.');
    if (dot <= 0 || dot == safeName.length() - 1) {
      throw new IllegalArgumentException("The document must have a supported file extension.");
    }
    String extension = safeName.substring(dot + 1).toLowerCase(Locale.ROOT);
    if (!ALLOWED_EXTENSIONS.contains(extension)) {
      throw new IllegalArgumentException("Supported formats: PDF, PNG, JPG, DOCX and XLSX.");
    }
    validateFileSignature(extension, file);
    Path projectDirectory = root.resolve(projectId).normalize();
    if (!projectDirectory.startsWith(root)) {
      throw new SecurityException("Invalid project storage path.");
    }
    Files.createDirectories(projectDirectory);
    Path realRoot = root.toRealPath();
    Path realProjectDirectory = projectDirectory.toRealPath();
    if (!realProjectDirectory.startsWith(realRoot)) {
      throw new SecurityException("Project storage directory resolves outside the upload root.");
    }
    String storageKey = UUID.randomUUID() + "." + extension;
    Path target = realProjectDirectory.resolve(storageKey).normalize();
    if (!target.startsWith(realProjectDirectory)) {
      throw new SecurityException("Invalid document storage path.");
    }
    try (var input = file.getInputStream()) {
      Files.copy(input, target);
    }
    return new StoredDocument(storageKey, safeName, mimeTypeForExtension(extension));
  }

  public StoredDocument storeTask(String projectId, Integer taskId, MultipartFile file) throws IOException {
    validateProjectId(projectId);
    if (taskId == null || taskId <= 0) {
      throw new IllegalArgumentException("Invalid task identifier for attachment storage.");
    }
    if (file == null || file.isEmpty()) {
      throw new IllegalArgumentException("Choose a non-empty attachment.");
    }
    if (file.getSize() > 20L * 1024L * 1024L) {
      throw new IllegalArgumentException("Attachments must be 20 MB or smaller.");
    }
    String original = file.getOriginalFilename() == null ? "attachment" : file.getOriginalFilename();
    String safeName = Paths.get(original.replace('\\', '/')).getFileName().toString();
    if (safeName.length() > 255) {
      throw new IllegalArgumentException("Attachment filename must be 255 characters or fewer.");
    }
    int dot = safeName.lastIndexOf('.');
    if (dot <= 0 || dot == safeName.length() - 1) {
      throw new IllegalArgumentException("The attachment must have a supported file extension.");
    }
    String extension = safeName.substring(dot + 1).toLowerCase(Locale.ROOT);
    if (!ALLOWED_EXTENSIONS.contains(extension)) {
      throw new IllegalArgumentException("Supported formats: PDF, PNG, JPG, DOCX and XLSX.");
    }
    validateFileSignature(extension, file);
    Path taskDirectory = root.resolve(projectId).resolve("tasks").resolve(taskId.toString()).normalize();
    if (!taskDirectory.startsWith(root)) {
      throw new SecurityException("Invalid task attachment storage path.");
    }
    Files.createDirectories(taskDirectory);
    Path realRoot = root.toRealPath();
    Path realTaskDirectory = taskDirectory.toRealPath();
    if (!realTaskDirectory.startsWith(realRoot)) {
      throw new SecurityException("Task attachment directory resolves outside the upload root.");
    }
    String storageKey = UUID.randomUUID() + "." + extension;
    Path target = realTaskDirectory.resolve(storageKey).normalize();
    if (!target.startsWith(realTaskDirectory)) {
      throw new SecurityException("Invalid attachment storage path.");
    }
    try (var input = file.getInputStream()) {
      Files.copy(input, target);
    }
    return new StoredDocument(storageKey, safeName, mimeTypeForExtension(extension));
  }

  public Resource loadTask(String projectId, Integer taskId, String storageKey) throws IOException {
    validateProjectId(projectId);
    if (taskId == null || taskId <= 0
        || storageKey == null
        || !storageKey.matches("[a-fA-F0-9-]{36}\\.(pdf|png|jpg|jpeg|docx|xlsx)")) {
      throw new IllegalArgumentException("This attachment is not stored in the secure attachment store.");
    }
    Path taskDirectory = root.resolve(projectId).resolve("tasks").resolve(taskId.toString()).normalize();
    if (!taskDirectory.startsWith(root) || !Files.isDirectory(taskDirectory)) {
      throw new java.nio.file.NoSuchFileException("Task attachment directory not found.");
    }
    Path realRoot = root.toRealPath();
    Path realTaskDirectory = taskDirectory.toRealPath();
    if (!realTaskDirectory.startsWith(realRoot)) {
      throw new SecurityException("Task attachment directory resolves outside the upload root.");
    }
    Path target = realTaskDirectory.resolve(storageKey).normalize();
    if (!target.startsWith(realTaskDirectory) || !Files.isRegularFile(target) || !Files.isReadable(target)) {
      throw new java.nio.file.NoSuchFileException("Task attachment file not found.");
    }
    Path realTarget = target.toRealPath();
    if (!realTarget.startsWith(realTaskDirectory)) {
      throw new SecurityException("Task attachment resolves outside its task directory.");
    }
    return new FileSystemResource(realTarget);
  }

  private void validateProjectId(String projectId) {
    if (projectId == null || !projectId.matches("[A-Za-z0-9_-]{1,20}")) {
      throw new IllegalArgumentException("Invalid project identifier for document storage.");
    }
  }

  private void validateFileSignature(String extension, MultipartFile file) throws IOException {
    byte[] header;
    try (var input = file.getInputStream()) {
      header = input.readNBytes(8);
    }
    boolean valid = switch (extension) {
      case "pdf" -> startsWith(header, new byte[] {0x25, 0x50, 0x44, 0x46, 0x2D});
      case "png" -> startsWith(header, new byte[] {
          (byte) 0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A});
      case "jpg", "jpeg" -> startsWith(header, new byte[] {(byte) 0xFF, (byte) 0xD8, (byte) 0xFF});
      case "docx", "xlsx" -> startsWith(header, new byte[] {0x50, 0x4B, 0x03, 0x04});
      default -> false;
    };
    if (!valid) {
      throw new IllegalArgumentException("The uploaded file content does not match its extension.");
    }
  }

  private boolean startsWith(byte[] actual, byte[] signature) {
    if (actual.length < signature.length) return false;
    for (int i = 0; i < signature.length; i++) {
      if (actual[i] != signature[i]) return false;
    }
    return true;
  }

  public Resource load(String projectId, String storageKey) throws IOException {
    validateProjectId(projectId);
    if (storageKey == null || !storageKey.matches("[a-fA-F0-9-]{36}\\.(pdf|png|jpg|jpeg|docx|xlsx)")) {
      throw new IllegalArgumentException("This document is not stored in the secure document store.");
    }
    Path projectDirectory = root.resolve(projectId).normalize();
    if (!projectDirectory.startsWith(root) || !Files.isDirectory(projectDirectory)) {
      throw new java.nio.file.NoSuchFileException("Project document directory not found.");
    }
    Path realRoot = root.toRealPath();
    Path realProjectDirectory = projectDirectory.toRealPath();
    if (!realProjectDirectory.startsWith(realRoot)) {
      throw new SecurityException("Project storage directory resolves outside the upload root.");
    }
    Path target = realProjectDirectory.resolve(storageKey).normalize();
    if (!target.startsWith(realProjectDirectory) || !Files.isRegularFile(target) || !Files.isReadable(target)) {
      throw new java.nio.file.NoSuchFileException("Document file not found.");
    }
    Path realTarget = target.toRealPath();
    if (!realTarget.startsWith(realProjectDirectory)) {
      throw new SecurityException("Document resolves outside its project storage directory.");
    }
    return new FileSystemResource(realTarget);
  }

  public String contentType(String storageKey) {
    String extension = storageKey.substring(storageKey.lastIndexOf('.') + 1).toLowerCase(Locale.ROOT);
    return mimeTypeForExtension(extension);
  }

  private String mimeTypeForExtension(String extension) {
    return switch (extension) {
      case "pdf" -> "application/pdf";
      case "png" -> "image/png";
      case "jpg", "jpeg" -> "image/jpeg";
      case "docx" -> "application/vnd.openxmlformats-officedocument.wordprocessingml.document";
      case "xlsx" -> "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet";
      default -> "application/octet-stream";
    };
  }

  public record StoredDocument(String storageKey, String originalName, String contentType) {}
}
