package com.knrdreamhomes.erp.model;

import jakarta.persistence.*;
import java.math.BigDecimal;
import java.time.LocalDate;
import java.time.LocalDateTime;

@Entity
@Table(name="employee_payroll", uniqueConstraints=@UniqueConstraint(name="uq_employee_payroll_period",columnNames={"user_id","pay_period"}))
public class EmployeePayroll {
 @Id @GeneratedValue(strategy=GenerationType.IDENTITY) private Long id;
 @Column(name="user_id",nullable=false,length=20) private String userId;
 @Column(name="employee_name",nullable=false,length=120) private String employeeName;
 @Column(name="pay_period",nullable=false,length=7) private String payPeriod;
 @Column(name="basic_pay",nullable=false,precision=14,scale=2) private BigDecimal basicPay=BigDecimal.ZERO;
 @Column(nullable=false,precision=14,scale=2) private BigDecimal allowances=BigDecimal.ZERO;
 @Column(nullable=false,precision=14,scale=2) private BigDecimal deductions=BigDecimal.ZERO;
 @Column(name="net_pay",nullable=false,precision=14,scale=2) private BigDecimal netPay=BigDecimal.ZERO;
 @Column(nullable=false,length=20) private String status="DRAFT";
 @Column(name="payment_date") private LocalDate paymentDate;
 @Column(length=500) private String remarks;
 @Column(name="created_by",nullable=false,length=20) private String createdBy;
 @Column(name="created_at",nullable=false) private LocalDateTime createdAt=LocalDateTime.now();
 public Long getId(){return id;} public String getUserId(){return userId;} public void setUserId(String v){userId=v;}
 public String getEmployeeName(){return employeeName;} public void setEmployeeName(String v){employeeName=v;}
 public String getPayPeriod(){return payPeriod;} public void setPayPeriod(String v){payPeriod=v;}
 public BigDecimal getBasicPay(){return basicPay;} public void setBasicPay(BigDecimal v){basicPay=v;}
 public BigDecimal getAllowances(){return allowances;} public void setAllowances(BigDecimal v){allowances=v;}
 public BigDecimal getDeductions(){return deductions;} public void setDeductions(BigDecimal v){deductions=v;}
 public BigDecimal getNetPay(){return netPay;} public void setNetPay(BigDecimal v){netPay=v;}
 public String getStatus(){return status;} public void setStatus(String v){status=v;}
 public LocalDate getPaymentDate(){return paymentDate;} public void setPaymentDate(LocalDate v){paymentDate=v;}
 public String getRemarks(){return remarks;} public void setRemarks(String v){remarks=v;}
 public String getCreatedBy(){return createdBy;} public void setCreatedBy(String v){createdBy=v;}
 public LocalDateTime getCreatedAt(){return createdAt;}
}