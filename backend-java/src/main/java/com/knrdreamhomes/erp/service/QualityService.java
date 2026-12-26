package com.knrdreamhomes.erp.service;

import com.knrdreamhomes.erp.model.CubeTestReport;
import com.knrdreamhomes.erp.model.HandoverChecklist;
import com.knrdreamhomes.erp.model.LeakTestRecord;
import com.knrdreamhomes.erp.model.MaterialTestCertificate;
import com.knrdreamhomes.erp.model.SafetyIncident;
import com.knrdreamhomes.erp.model.SnagItem;
import com.knrdreamhomes.erp.repository.CubeTestReportRepository;
import com.knrdreamhomes.erp.repository.HandoverChecklistRepository;
import com.knrdreamhomes.erp.repository.LeakTestRecordRepository;
import com.knrdreamhomes.erp.repository.MaterialTestCertificateRepository;
import com.knrdreamhomes.erp.repository.SafetyIncidentRepository;
import com.knrdreamhomes.erp.repository.SnagItemRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;
import java.util.NoSuchElementException;
import java.util.UUID;

@Service
public class QualityService {

  private final CubeTestReportRepository cubeTests;
  private final MaterialTestCertificateRepository certificates;
  private final LeakTestRecordRepository leakTests;
  private final SafetyIncidentRepository incidents;
  private final SnagItemRepository snags;
  private final HandoverChecklistRepository handovers;

  public QualityService(
      CubeTestReportRepository cubeTests,
      MaterialTestCertificateRepository certificates,
      LeakTestRecordRepository leakTests,
      SafetyIncidentRepository incidents,
      SnagItemRepository snags,
      HandoverChecklistRepository handovers) {
    this.cubeTests = cubeTests;
    this.certificates = certificates;
    this.leakTests = leakTests;
    this.incidents = incidents;
    this.snags = snags;
    this.handovers = handovers;
  }

  public List<CubeTestReport> listCubeTests(String projectId) {
    return cubeTests.findByProjectIdOrderByTestDateDesc(projectId);
  }

  @Transactional
  public CubeTestReport saveCubeTest(CubeTestReport report) {
    if (report.getId() == null || report.getId().isBlank()) {
      report.setId("CUBE-" + shortId());
    }
    return cubeTests.save(report);
  }

  public List<MaterialTestCertificate> listCertificates(String projectId) {
    return certificates.findByProjectIdOrderByCertDateDesc(projectId);
  }

  @Transactional
  public MaterialTestCertificate saveCertificate(MaterialTestCertificate cert) {
    if (cert.getId() == null || cert.getId().isBlank()) {
      cert.setId("CERT-" + shortId());
    }
    return certificates.save(cert);
  }

  public List<LeakTestRecord> listLeakTests(String projectId) {
    return leakTests.findByProjectIdOrderByTestDateDesc(projectId);
  }

  @Transactional
  public LeakTestRecord saveLeakTest(LeakTestRecord record) {
    if (record.getId() == null || record.getId().isBlank()) {
      record.setId("LEAK-" + shortId());
    }
    return leakTests.save(record);
  }

  public List<SafetyIncident> listIncidents(String projectId) {
    return incidents.findByProjectIdOrderByIncidentDateDesc(projectId);
  }

  @Transactional
  public SafetyIncident saveIncident(SafetyIncident incident) {
    if (incident.getId() == null || incident.getId().isBlank()) {
      incident.setId("INC-" + shortId());
    }
    return incidents.save(incident);
  }

  public List<SnagItem> listSnags(String projectId) {
    return snags.findByProjectId(projectId);
  }

  @Transactional
  public SnagItem saveSnag(SnagItem snag) {
    if (snag.getId() == null || snag.getId().isBlank()) {
      snag.setId("SNG-" + shortId());
    }
    return snags.save(snag);
  }

  public HandoverChecklist getHandover(String projectId) {
    return handovers.findById(projectId)
        .orElseThrow(() -> new NoSuchElementException("Handover checklist not found for project: " + projectId));
  }

  @Transactional
  public HandoverChecklist saveHandover(HandoverChecklist checklist) {
    return handovers.save(checklist);
  }

  private String shortId() {
    return UUID.randomUUID().toString().replace("-", "").substring(0, 8).toUpperCase();
  }
}
