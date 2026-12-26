package com.knrdreamhomes.erp.model;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;

import java.math.BigDecimal;

@Entity
@Table(name = "material_plans")
public class MaterialPlan {
  @Id
  @GeneratedValue(strategy = GenerationType.IDENTITY)
  private Integer id;

  @Column(name = "project_id")
  private String projectId;

  @Column(nullable = false)
  private String material;

  @Column(nullable = false)
  private String unit;

  @Column(name = "planned_qty", precision = 12, scale = 2)
  private BigDecimal plannedQty = BigDecimal.ZERO;

  @Column(name = "issued_qty", precision = 12, scale = 2)
  private BigDecimal issuedQty = BigDecimal.ZERO;

  @Column(name = "actual_qty", precision = 12, scale = 2)
  private BigDecimal actualQty = BigDecimal.ZERO;

  @Column(name = "wastage_qty", precision = 12, scale = 2)
  private BigDecimal wastageQty = BigDecimal.ZERO;

  @Column(name = "return_qty", precision = 12, scale = 2)
  private BigDecimal returnQty = BigDecimal.ZERO;

  @Column(name = "estimated_rate", precision = 12, scale = 2)
  private BigDecimal estimatedRate = BigDecimal.ZERO;

  @Column(name = "actual_rate", precision = 12, scale = 2)
  private BigDecimal actualRate = BigDecimal.ZERO;

  public Integer getId() { return id; }
  public void setId(Integer id) { this.id = id; }
  public String getProjectId() { return projectId; }
  public void setProjectId(String projectId) { this.projectId = projectId; }
  public String getMaterial() { return material; }
  public void setMaterial(String material) { this.material = material; }
  public String getUnit() { return unit; }
  public void setUnit(String unit) { this.unit = unit; }
  public BigDecimal getPlannedQty() { return plannedQty; }
  public void setPlannedQty(BigDecimal plannedQty) { this.plannedQty = plannedQty; }
  public BigDecimal getIssuedQty() { return issuedQty; }
  public void setIssuedQty(BigDecimal issuedQty) { this.issuedQty = issuedQty; }
  public BigDecimal getActualQty() { return actualQty; }
  public void setActualQty(BigDecimal actualQty) { this.actualQty = actualQty; }
  public BigDecimal getWastageQty() { return wastageQty; }
  public void setWastageQty(BigDecimal wastageQty) { this.wastageQty = wastageQty; }
  public BigDecimal getReturnQty() { return returnQty; }
  public void setReturnQty(BigDecimal returnQty) { this.returnQty = returnQty; }
  public BigDecimal getEstimatedRate() { return estimatedRate; }
  public void setEstimatedRate(BigDecimal estimatedRate) { this.estimatedRate = estimatedRate; }
  public BigDecimal getActualRate() { return actualRate; }
  public void setActualRate(BigDecimal actualRate) { this.actualRate = actualRate; }
}
