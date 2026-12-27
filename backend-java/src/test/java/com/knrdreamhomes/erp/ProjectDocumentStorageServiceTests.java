package com.knrdreamhomes.erp;

import com.knrdreamhomes.erp.service.ProjectDocumentStorageService;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.io.TempDir;
import org.springframework.mock.web.MockMultipartFile;

import java.nio.file.Files;
import java.nio.file.Path;

import static org.junit.jupiter.api.Assertions.*;

class ProjectDocumentStorageServiceTests {

  @TempDir
  Path tempDir;

  @Test
  void storesAndLoadsDocumentInsideProjectFolder() throws Exception {
    ProjectDocumentStorageService storage =
        new ProjectDocumentStorageService(tempDir.toString());
    MockMultipartFile upload = new MockMultipartFile(
        "file", "building-plan.pdf", "application/pdf", "%PDF-test".getBytes());

    ProjectDocumentStorageService.StoredDocument stored =
        storage.store("PRJ-100", upload);

    assertEquals("building-plan.pdf", stored.originalName());
    assertTrue(stored.storageKey().endsWith(".pdf"));
    assertTrue(storage.load("PRJ-100", stored.storageKey()).exists());
    assertEquals("application/pdf", storage.contentType(stored.storageKey()));
    assertTrue(Files.exists(tempDir.resolve("PRJ-100").resolve(stored.storageKey())));
  }

  @Test
  void rejectsUnsupportedExtensionsAndEmptyFiles() {
    ProjectDocumentStorageService storage =
        new ProjectDocumentStorageService(tempDir.toString());
    MockMultipartFile executable = new MockMultipartFile(
        "file", "payload.exe", "application/octet-stream", new byte[] {1, 2, 3});
    MockMultipartFile empty = new MockMultipartFile(
        "file", "empty.pdf", "application/pdf", new byte[0]);
    MockMultipartFile mislabeled = new MockMultipartFile(
        "file", "not-really-a-pdf.pdf", "application/pdf", "not a PDF".getBytes());

    assertThrows(IllegalArgumentException.class,
        () -> storage.store("PRJ-100", executable));
    assertThrows(IllegalArgumentException.class,
        () -> storage.store("PRJ-100", empty));
    assertThrows(IllegalArgumentException.class,
        () -> storage.store("PRJ-100", mislabeled));
  }

  @Test
  void rejectsTraversalAndUnknownStorageKeys() throws Exception {
    ProjectDocumentStorageService storage =
        new ProjectDocumentStorageService(tempDir.toString());

    assertThrows(IllegalArgumentException.class,
        () -> storage.store("../outside", new MockMultipartFile(
            "file", "plan.pdf", "application/pdf", new byte[] {1})));
    assertThrows(IllegalArgumentException.class,
        () -> storage.load("PRJ-100", "../outside.pdf"));
  }
}
