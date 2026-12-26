package com.knrdreamhomes.erp.model;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.Table;

@Entity
@Table(name = "project_financial_closure")
public class ProjectFinancialClosure {
  @Id
  @Column(name = "project_id")
  private String projectId;

  @Column(name = "original_contract_value")
  private long originalContractValue;

  @Column(name = "revised_contract_value")
  private long revisedContractValue;

  @Column(name = "customer_receipts")
  private long customerReceipts;

  @Column(name = "supplier_dues")
  private long supplierDues;

  @Column(name = "subcontractor_dues")
  private long subcontractorDues;

  public String getProjectId() { return projectId; }
  public void setProjectId(String projectId) { this.projectId = projectId; }
  public long getOriginalContractValue() { return originalContractValue; }
  public void setOriginalContractValue(long originalContractValue) { this.originalContractValue = originalContractValue; }
  public long getRevisedContractValue() { return revisedContractValue; }
  public void setRevisedContractValue(long revisedContractValue) { this.revisedContractValue = revisedContractValue; }
  public long getCustomerReceipts() { return customerReceipts; }
  public void setCustomerReceipts(long customerReceipts) { this.customerReceipts = customerReceipts; }
  public long getSupplierDues() { return supplierDues; }
  public void setSupplierDues(long supplierDues) { this.supplierDues = supplierDues; }
  public long getSubcontractorDues() { return subcontractorDues; }
  public void setSubcontractorDues(long subcontractorDues) { this.subcontractorDues = subcontractorDues; }
}
