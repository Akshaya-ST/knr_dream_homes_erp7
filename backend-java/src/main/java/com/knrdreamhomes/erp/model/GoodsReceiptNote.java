package com.knrdreamhomes.erp.model;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.Table;

import java.math.BigDecimal;
import java.time.LocalDate;

@Entity
@Table(name = "goods_receipt_notes")
public class GoodsReceiptNote {
  @Id
  private String id;

  @Column(name = "po_id")
  private String poId;

  @Column(name = "project_id")
  private String projectId;

  private String vendor;
  private String material;

  @Column(name = "received_qty", precision = 12, scale = 2)
  private BigDecimal receivedQty;

  private String unit;

  @Column(name = "received_date")
  private LocalDate receivedDate = LocalDate.now();

  @Column(name = "challan_no")
  private String challanNo;

  private String remarks;

  public String getId() { return id; }
  public void setId(String id) { this.id = id; }
  public String getPoId() { return poId; }
  public void setPoId(String poId) { this.poId = poId; }
  public String getProjectId() { return projectId; }
  public void setProjectId(String projectId) { this.projectId = projectId; }
  public String getVendor() { return vendor; }
  public void setVendor(String vendor) { this.vendor = vendor; }
  public String getMaterial() { return material; }
  public void setMaterial(String material) { this.material = material; }
  public BigDecimal getReceivedQty() { return receivedQty; }
  public void setReceivedQty(BigDecimal receivedQty) { this.receivedQty = receivedQty; }
  public String getUnit() { return unit; }
  public void setUnit(String unit) { this.unit = unit; }
  public LocalDate getReceivedDate() { return receivedDate; }
  public void setReceivedDate(LocalDate receivedDate) { this.receivedDate = receivedDate; }
  public String getChallanNo() { return challanNo; }
  public void setChallanNo(String challanNo) { this.challanNo = challanNo; }
  public String getRemarks() { return remarks; }
  public void setRemarks(String remarks) { this.remarks = remarks; }
}
