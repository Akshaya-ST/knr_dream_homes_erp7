package com.knrdreamhomes.erp.model;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.Table;

import java.time.LocalDateTime;

@Entity
@Table(name = "handover_checklists")
public class HandoverChecklist {
  @Id
  @Column(name = "project_id")
  private String projectId;

  @Column(name = "final_inspection_done")
  private boolean finalInspectionDone;

  @Column(name = "final_cleaning_done")
  private boolean finalCleaningDone;

  @Column(name = "as_built_drawings_handed_over")
  private boolean asBuiltDrawingsHandedOver;

  @Column(name = "occupancy_certificate_provided")
  private boolean occupancyCertificateProvided;

  @Column(name = "warranties_and_manuals_handed_over")
  private boolean warrantiesAndManualsHandedOver;

  @Column(name = "key_handover_acknowledged")
  private boolean keyHandoverAcknowledged;

  @Column(name = "customer_feedback_received")
  private boolean customerFeedbackReceived;

  @Column(name = "closure_approved_by_md")
  private boolean closureApprovedByMd;

  @Column(name = "customer_feedback")
  private String customerFeedback;

  @Column(name = "md_remarks")
  private String mdRemarks;

  @Column(name = "closed_on")
  private LocalDateTime closedOn;

  public String getProjectId() { return projectId; }
  public void setProjectId(String projectId) { this.projectId = projectId; }
  public boolean isFinalInspectionDone() { return finalInspectionDone; }
  public void setFinalInspectionDone(boolean finalInspectionDone) { this.finalInspectionDone = finalInspectionDone; }
  public boolean isFinalCleaningDone() { return finalCleaningDone; }
  public void setFinalCleaningDone(boolean finalCleaningDone) { this.finalCleaningDone = finalCleaningDone; }
  public boolean isAsBuiltDrawingsHandedOver() { return asBuiltDrawingsHandedOver; }
  public void setAsBuiltDrawingsHandedOver(boolean asBuiltDrawingsHandedOver) { this.asBuiltDrawingsHandedOver = asBuiltDrawingsHandedOver; }
  public boolean isOccupancyCertificateProvided() { return occupancyCertificateProvided; }
  public void setOccupancyCertificateProvided(boolean occupancyCertificateProvided) { this.occupancyCertificateProvided = occupancyCertificateProvided; }
  public boolean isWarrantiesAndManualsHandedOver() { return warrantiesAndManualsHandedOver; }
  public void setWarrantiesAndManualsHandedOver(boolean warrantiesAndManualsHandedOver) { this.warrantiesAndManualsHandedOver = warrantiesAndManualsHandedOver; }
  public boolean isKeyHandoverAcknowledged() { return keyHandoverAcknowledged; }
  public void setKeyHandoverAcknowledged(boolean keyHandoverAcknowledged) { this.keyHandoverAcknowledged = keyHandoverAcknowledged; }
  public boolean isCustomerFeedbackReceived() { return customerFeedbackReceived; }
  public void setCustomerFeedbackReceived(boolean customerFeedbackReceived) { this.customerFeedbackReceived = customerFeedbackReceived; }
  public boolean isClosureApprovedByMd() { return closureApprovedByMd; }
  public void setClosureApprovedByMd(boolean closureApprovedByMd) { this.closureApprovedByMd = closureApprovedByMd; }
  public String getCustomerFeedback() { return customerFeedback; }
  public void setCustomerFeedback(String customerFeedback) { this.customerFeedback = customerFeedback; }
  public String getMdRemarks() { return mdRemarks; }
  public void setMdRemarks(String mdRemarks) { this.mdRemarks = mdRemarks; }
  public LocalDateTime getClosedOn() { return closedOn; }
  public void setClosedOn(LocalDateTime closedOn) { this.closedOn = closedOn; }
}
