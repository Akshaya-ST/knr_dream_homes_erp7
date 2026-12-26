package com.knrdreamhomes.erp.service;

import java.util.List;
import java.util.Objects;
import java.util.UUID;

import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import com.knrdreamhomes.erp.model.GoodsReceiptNote;
import com.knrdreamhomes.erp.model.LabourRecord;
import com.knrdreamhomes.erp.model.MaterialIssue;
import com.knrdreamhomes.erp.model.MaterialPlan;
import com.knrdreamhomes.erp.repository.GoodsReceiptNoteRepository;
import com.knrdreamhomes.erp.repository.LabourRecordRepository;
import com.knrdreamhomes.erp.repository.MaterialIssueRepository;
import com.knrdreamhomes.erp.repository.MaterialPlanRepository;

@Service
public class MaterialService {

  private final MaterialPlanRepository plans;
  private final GoodsReceiptNoteRepository grns;
  private final MaterialIssueRepository issues;
  private final LabourRecordRepository labour;

  public MaterialService(
      MaterialPlanRepository plans,
      GoodsReceiptNoteRepository grns,
      MaterialIssueRepository issues,
      LabourRecordRepository labour) {
    this.plans = plans;
    this.grns = grns;
    this.issues = issues;
    this.labour = labour;
  }

  public List<MaterialPlan> listPlans(String projectId) {
    return plans.findByProjectId(projectId);
  }

  @Transactional
  public MaterialPlan savePlan(MaterialPlan plan) {
    return plans.save(Objects.requireNonNull(plan, "Material plan is required"));
  }

  public List<GoodsReceiptNote> listGrns(String projectId) {
    return grns.findByProjectIdOrderByReceivedDateDesc(projectId);
  }

  @Transactional
  public GoodsReceiptNote saveGrn(GoodsReceiptNote grn) {
    if (grn.getId() == null || grn.getId().isBlank()) {
      grn.setId("GRN-" + UUID.randomUUID().toString().replace("-", "").substring(0, 8).toUpperCase());
    }
    return grns.save(grn);
  }

  public List<MaterialIssue> listIssues(String projectId) {
    return issues.findByProjectIdOrderByIssueDateDesc(projectId);
  }

  @Transactional
  public MaterialIssue saveIssue(MaterialIssue issue) {
    if (issue.getId() == null || issue.getId().isBlank()) {
      issue.setId("ISS-" + UUID.randomUUID().toString().replace("-", "").substring(0, 8).toUpperCase());
    }
    return issues.save(issue);
  }

  public List<LabourRecord> listLabour(String projectId) {
    return labour.findByProjectIdOrderByWorkDateDesc(projectId);
  }

  @Transactional
  public LabourRecord saveLabour(LabourRecord record) {
    if (record.getId() == null || record.getId().isBlank()) {
      record.setId("LAB-" + UUID.randomUUID().toString().replace("-", "").substring(0, 8).toUpperCase());
    }
    return labour.save(record);
  }
}