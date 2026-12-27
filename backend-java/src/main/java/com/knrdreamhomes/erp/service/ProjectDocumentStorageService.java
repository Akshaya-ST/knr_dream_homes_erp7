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
    Path projectDirectory = root.resolve(projectId).normalize();
    if (!projectDirectory.startsWith(root)) {
      throw new SecurityException("Invalid project storage path.");
    }
    Files.createDirectories(projectDirectory);
    String storageKey = UUID.randomUUID() + "." + extension;
    Path target = projectDirectory.resolve(storageKey).normalize();
    if (!target.startsWith(projectDirectory)) {
      throw new SecurityException("Invalid document storage path.");
    }
    try (var input = file.getInputStream()) {
      Files.copy(input, target);
    }
    return new StoredDocument(storageKey, safeName, mimeTypeForExtension(extension));
  }

  public Resource load(String projectId, String storageKey) throws IOException {
    if (storageKey == null || !storageKey.matches("[a-fA-F0-9-]{36}\\.(pdf|png|jpg|jpeg|docx|xlsx)")) {
      throw new IllegalArgumentException("This document is not stored in the secure document store.");
    }
    Path projectDirectory = root.resolve(projectId).normalize();
    Path target = projectDirectory.resolve(storageKey).normalize();
    if (!target.startsWith(projectDirectory) || !Files.isRegularFile(target) || !Files.isReadable(target)) {
      throw new java.nio.file.NoSuchFileException("Document file not found.");
    }
    return new FileSystemResource(target);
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
