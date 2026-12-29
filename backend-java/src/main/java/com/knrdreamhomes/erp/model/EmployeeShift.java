package com.knrdreamhomes.erp.model;

import jakarta.persistence.*;
import java.time.LocalDate;
import java.time.LocalTime;

@Entity
@Table(name="employee_shifts", indexes=@Index(name="idx_employee_shift_date", columnList="user_id,shift_date"))
public class EmployeeShift {
 @Id @GeneratedValue(strategy=GenerationType.IDENTITY) private Long id;
 @Column(name="user_id",nullable=false,length=20) private String userId;
 @Column(name="employee_name",nullable=false,length=120) private String employeeName;
 @Column(name="shift_name",nullable=false,length=80) private String shiftName;
 @Column(name="shift_date",nullable=false) private LocalDate shiftDate;
 @Column(name="start_time",nullable=false) private LocalTime startTime;
 @Column(name="end_time",nullable=false) private LocalTime endTime;
 @Column(name="break_minutes",nullable=false) private Integer breakMinutes=0;
 @Column(length=500) private String notes;
 @Column(name="created_by",nullable=false,length=20) private String createdBy;
 @Column(name="created_at",nullable=false) private java.time.LocalDateTime createdAt=java.time.LocalDateTime.now();
 public Long getId(){return id;} public String getUserId(){return userId;} public void setUserId(String v){userId=v;}
 public String getEmployeeName(){return employeeName;} public void setEmployeeName(String v){employeeName=v;}
 public String getShiftName(){return shiftName;} public void setShiftName(String v){shiftName=v;}
 public LocalDate getShiftDate(){return shiftDate;} public void setShiftDate(LocalDate v){shiftDate=v;}
 public LocalTime getStartTime(){return startTime;} public void setStartTime(LocalTime v){startTime=v;}
 public LocalTime getEndTime(){return endTime;} public void setEndTime(LocalTime v){endTime=v;}
 public Integer getBreakMinutes(){return breakMinutes;} public void setBreakMinutes(Integer v){breakMinutes=v;}
 public String getNotes(){return notes;} public void setNotes(String v){notes=v;}
 public String getCreatedBy(){return createdBy;} public void setCreatedBy(String v){createdBy=v;}
 public java.time.LocalDateTime getCreatedAt(){return createdAt;}
}