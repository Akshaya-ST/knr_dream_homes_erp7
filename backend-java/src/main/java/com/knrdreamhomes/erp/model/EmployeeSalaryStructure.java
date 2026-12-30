package com.knrdreamhomes.erp.model;

import jakarta.persistence.*;
import java.math.BigDecimal;
import java.time.LocalDate;
import java.time.LocalDateTime;

@Entity
@Table(name="employee_salary_structures", uniqueConstraints=@UniqueConstraint(
    name="uq_employee_salary_structure_user", columnNames={"user_id"}))
public class EmployeeSalaryStructure {
  @Id @GeneratedValue(strategy=GenerationType.IDENTITY) private Long id;
  @Column(name="user_id",nullable=false,length=20) private String userId;
  @Column(name="employee_name",nullable=false,length=120) private String employeeName;
  @Column(name="basic_pay",nullable=false,precision=14,scale=2) private BigDecimal basicPay=BigDecimal.ZERO;
  @Column(nullable=false,precision=14,scale=2) private BigDecimal allowances=BigDecimal.ZERO;
  @Column(nullable=false,precision=14,scale=2) private BigDecimal deductions=BigDecimal.ZERO;
  @Column(name="effective_from",nullable=false) private LocalDate effectiveFrom;
  @Column(name="updated_by",nullable=false,length=20) private String updatedBy;
  @Column(name="updated_at",nullable=false) private LocalDateTime updatedAt=LocalDateTime.now();
  public Long getId(){return id;} public String getUserId(){return userId;} public void setUserId(String v){userId=v;}
  public String getEmployeeName(){return employeeName;} public void setEmployeeName(String v){employeeName=v;}
  public BigDecimal getBasicPay(){return basicPay;} public void setBasicPay(BigDecimal v){basicPay=v;}
  public BigDecimal getAllowances(){return allowances;} public void setAllowances(BigDecimal v){allowances=v;}
  public BigDecimal getDeductions(){return deductions;} public void setDeductions(BigDecimal v){deductions=v;}
  public LocalDate getEffectiveFrom(){return effectiveFrom;} public void setEffectiveFrom(LocalDate v){effectiveFrom=v;}
  public String getUpdatedBy(){return updatedBy;} public void setUpdatedBy(String v){updatedBy=v;}
  public LocalDateTime getUpdatedAt(){return updatedAt;} public void setUpdatedAt(LocalDateTime v){updatedAt=v;}
}
