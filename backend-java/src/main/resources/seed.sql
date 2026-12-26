-- =====================================================================
-- KNR DREAM HOMES ERP - Seed Data for knr_erp_db
-- =====================================================================

-- 1. USERS (9 demo accounts; replace password_hash with real BCrypt hashes)
INSERT INTO users (id, employee_code, full_name, email, mobile, department, designation, username, password_hash, role, approval_value_limit, assigned_project_ids)
VALUES
('USR-001','EMP-ADMIN','System Administrator','admin@knrdreamhomes.com','+91 90000 00001','IT / Systems','System Admin','admin','$2b$10$REPLACE_WITH_BCRYPT_HASH','superAdmin',0,'{}'),
('USR-002','EMP-MD','Rahul R','md@knrdreamhomes.com','+91 90000 00002','Management','Managing Director','md','$2b$10$REPLACE_WITH_BCRYPT_HASH','managingDirector',10000000,'{PRJ-001,PRJ-002}'),
('USR-003','EMP-PM01','S. Prakash','pm@knrdreamhomes.com','+91 90000 00003','Project Management','Project Manager','pm','$2b$10$REPLACE_WITH_BCRYPT_HASH','projectManager',250000,'{PRJ-001,PRJ-002}'),
('USR-004','EMP-SE01','R. Karthik','site@knrdreamhomes.com','+91 90000 00004','Project Execution','Site Engineer','site','$2b$10$REPLACE_WITH_BCRYPT_HASH','siteEngineer',0,'{PRJ-001}'),
('USR-005','EMP-SP01','Store & Purchase Officer','stock@knrdreamhomes.com','+91 90000 00005','Stores & Purchase','Stock / Purchase Officer','stock','$2b$10$REPLACE_WITH_BCRYPT_HASH','storePurchaseOfficer',0,'{}'),
('USR-006','EMP-FN01','K. Arun','finance@knrdreamhomes.com','+91 90000 00006','Finance','Finance Officer','finance','$2b$10$REPLACE_WITH_BCRYPT_HASH','financeOfficer',100000,'{}'),
('USR-007','EMP-HR01','HR Admin','hr@knrdreamhomes.com','+91 90000 00007','HR & Admin','HR Admin','hr','$2b$10$REPLACE_WITH_BCRYPT_HASH','hrAdmin',0,'{}'),
('USR-008','EMP-TR01','Trainee Engineer','trainee@knrdreamhomes.com','+91 90000 00008','Project Execution','Trainee','trainee','$2b$10$REPLACE_WITH_BCRYPT_HASH','trainee',0,'{PRJ-001}'),
('USR-009','CL-001','Suresh Kumar','suresh@client.com','+91 98400 11111','Client','Client','client','$2b$10$REPLACE_WITH_BCRYPT_HASH','client',0,'{PRJ-001}')
ON CONFLICT (id) DO NOTHING;

-- 2. PROJECTS (4 demo projects matching Flutter AppState)
INSERT INTO projects (id, name, client, client_mobile, client_email, manager, site_engineer, architect, structural_engineer, project_type, site_address, city, land_area_sqft, built_up_area_sqft, floors, bedrooms, bathrooms, contract_value, revised_contract_value, permit_number, agreement_number, soil_report_status, start_date, target_date, completed_on, status)
VALUES
('PRJ-001','KNR Residence – Kalapatti','Suresh Kumar','+91 98400 11111','suresh@client.com','S. Prakash','R. Karthik','Ar. Divya Associates','Er. Karthik Structurals','individualHouse','Plot 14, Kalapatti Main Road','Coimbatore',2400,2150,2,3,3,4250000,4495000,'CC/2026/0412','AGR/2026/019','Approved','2026-06-01','2026-12-31',NULL,'ONGOING'),
('PRJ-002','KNR Villa – Singanallur','Priya','+91 98400 22222','priya@client.com','S. Prakash','R. Karthik','Ar. Divya Associates','Er. Karthik Structurals','villa','Singanallur','Coimbatore',3200,3000,2,4,4,6800000,6800000,'CC/2026/0550','AGR/2026/032','Completed','2026-11-15','2027-06-30',NULL,'ONGOING'),
('PRJ-003','KNR Residency – Peelamedu','Aravind','+91 98400 33333','aravind@client.com','S. Prakash','R. Karthik','Ar. Divya Associates','Er. Karthik Structurals','apartment','Peelamedu','Coimbatore',2800,2600,3,3,4,5400000,5400000,'CC/2026/0499','AGR/2026/025','Approved','2026-08-10','2027-03-31',NULL,'ONGOING'),
('PRJ-004','KNR Dream Home – Avinashi Rd','Naveen','+91 98400 44444','naveen@client.com','S. Prakash','R. Karthik','Ar. Divya Associates','Er. Karthik Structurals','individualHouse','Avinashi Road','Coimbatore',2000,1900,2,3,2,3900000,3900000,'CC/2026/0101','AGR/2026/003','Approved','2026-01-12','2026-09-30','2026-09-30','COMPLETED')
ON CONFLICT (id) DO NOTHING;

-- 3. PROJECT ASSIGNMENTS
INSERT INTO project_assignments (project_id, user_id, assigned_by) VALUES
('PRJ-001','USR-003','USR-002'),
('PRJ-001','USR-004','USR-002'),
('PRJ-001','USR-008','USR-002'),
('PRJ-001','USR-009','USR-002'),
('PRJ-002','USR-003','USR-002'),
('PRJ-003','USR-003','USR-002'),
('PRJ-003','USR-004','USR-002'),
('PRJ-004','USR-003','USR-002')
ON CONFLICT DO NOTHING;

-- 4. 30 PROJECT STAGES FOR PRJ-001 (example complete sequence; repeat per project via Java seed runner if needed)
INSERT INTO project_stages (project_id, stage_number, activity_id, name, wbs_group, assigned_to, department, planned_start, planned_finish, progress, planned_qty, completed_qty, estimated_cost, actual_cost, inspection_status, approval_status)
VALUES
('PRJ-001', 1, 'ACT-01', 'Customer enquiry & requirement collection', 'preConstruction', 'S. Prakash', 'Design & Planning', '2026-06-01', '2026-06-08', 100, 100, 100, 150000, 150000, 'approved', 'approved'),
('PRJ-001', 2, 'ACT-02', 'Site visit, land verification & survey', 'preConstruction', 'S. Prakash', 'Design & Planning', '2026-06-08', '2026-06-15', 100, 100, 100, 150000, 150000, 'approved', 'approved'),
('PRJ-001', 3, 'ACT-03', 'Soil investigation and site assessment', 'preConstruction', 'S. Prakash', 'Design & Planning', '2026-06-15', '2026-06-22', 100, 100, 100, 150000, 150000, 'approved', 'approved'),
('PRJ-001', 4, 'ACT-04', 'Concept planning and architectural design', 'preConstruction', 'S. Prakash', 'Design & Planning', '2026-06-22', '2026-06-29', 100, 100, 100, 150000, 150000, 'approved', 'approved'),
('PRJ-001', 5, 'ACT-05', 'Structural and service design', 'preConstruction', 'S. Prakash', 'Design & Planning', '2026-06-29', '2026-07-06', 90, 100, 90, 150000, 135000, 'pending', 'pending'),
('PRJ-001', 6, 'ACT-06', 'Estimate, BOQ, quotation and budget approval', 'preConstruction', 'S. Prakash', 'Design & Planning', '2026-07-06', '2026-07-13', 100, 100, 100, 150000, 150000, 'approved', 'approved'),
('PRJ-001', 7, 'ACT-07', 'Agreement, scope finalisation and permissions', 'preConstruction', 'S. Prakash', 'Design & Planning', '2026-07-13', '2026-07-20', 100, 100, 100, 150000, 150000, 'approved', 'approved'),
('PRJ-001', 8, 'ACT-08', 'Site mobilisation and construction planning', 'preConstruction', 'S. Prakash', 'Design & Planning', '2026-07-20', '2026-07-27', 85, 100, 85, 150000, 127500, 'pending', 'pending'),
('PRJ-001', 9, 'ACT-09', 'Site clearing, setting out and benchmarks', 'civilWorks', 'R. Karthik', 'Civil Execution', '2026-07-27', '2026-08-03', 80, 100, 80, 150000, 120000, 'pending', 'pending'),
('PRJ-001', 10, 'ACT-10', 'Excavation and foundation work', 'civilWorks', 'R. Karthik', 'Civil Execution', '2026-08-03', '2026-08-10', 75, 100, 75, 150000, 112500, 'pending', 'pending'),
('PRJ-001', 11, 'ACT-11', 'Plinth beam, filling and compaction', 'civilWorks', 'R. Karthik', 'Civil Execution', '2026-08-10', '2026-08-17', 60, 100, 60, 150000, 90000, 'pending', 'pending'),
('PRJ-001', 12, 'ACT-12', 'Columns, beams, slabs and staircase', 'civilWorks', 'R. Karthik', 'Civil Execution', '2026-08-17', '2026-08-24', 40, 100, 40, 150000, 60000, 'pending', 'pending'),
('PRJ-001', 13, 'ACT-13', 'Masonry, lintels and roof works', 'civilWorks', 'R. Karthik', 'Civil Execution', '2026-08-24', '2026-08-31', 20, 100, 20, 150000, 30000, 'pending', 'pending'),
('PRJ-001', 14, 'ACT-14', 'Waterproofing and water testing', 'civilWorks', 'R. Karthik', 'Civil Execution', '2026-08-31', '2026-09-07', 0, 100, 0, 150000, 0, 'pending', 'pending'),
('PRJ-001', 15, 'ACT-15', 'Concealed electrical and plumbing installation', 'civilWorks', 'R. Karthik', 'Civil Execution', '2026-09-07', '2026-09-14', 0, 100, 0, 150000, 0, 'pending', 'pending'),
('PRJ-001', 16, 'ACT-16', 'Internal and external plastering', 'finishing', 'R. Karthik', 'Finishing', '2026-09-14', '2026-09-21', 0, 100, 0, 150000, 0, 'pending', 'pending'),
('PRJ-001', 17, 'ACT-17', 'Ceiling and surface preparation', 'finishing', 'R. Karthik', 'Finishing', '2026-09-21', '2026-09-28', 0, 100, 0, 150000, 0, 'pending', 'pending'),
('PRJ-001', 18, 'ACT-18', 'Flooring, skirting and wall tiles', 'finishing', 'R. Karthik', 'Finishing', '2026-09-28', '2026-10-05', 0, 100, 0, 150000, 0, 'pending', 'pending'),
('PRJ-001', 19, 'ACT-19', 'Doors, windows, grills and railings', 'finishing', 'R. Karthik', 'Finishing', '2026-10-05', '2026-10-12', 0, 100, 0, 150000, 0, 'pending', 'pending'),
('PRJ-001', 20, 'ACT-20', 'Putty, primer, painting and polishing', 'finishing', 'R. Karthik', 'Finishing', '2026-10-12', '2026-10-19', 0, 100, 0, 150000, 0, 'pending', 'pending'),
('PRJ-001', 21, 'ACT-21', 'Electrical and plumbing fixtures', 'finishing', 'R. Karthik', 'Finishing', '2026-10-19', '2026-10-26', 0, 100, 0, 150000, 0, 'pending', 'pending'),
('PRJ-001', 22, 'ACT-22', 'External works, drainage, driveway and landscaping', 'finishing', 'R. Karthik', 'Finishing', '2026-10-26', '2026-11-02', 0, 100, 0, 150000, 0, 'pending', 'pending'),
('PRJ-001', 23, 'ACT-23', 'Electrical safety and functional checks', 'testingHandover', 'R. Karthik', 'QA / Handover', '2026-11-02', '2026-11-09', 0, 100, 0, 150000, 0, 'pending', 'pending'),
('PRJ-001', 24, 'ACT-24', 'Plumbing, drainage and leak tests', 'testingHandover', 'R. Karthik', 'QA / Handover', '2026-11-09', '2026-11-16', 0, 100, 0, 150000, 0, 'pending', 'pending'),
('PRJ-001', 25, 'ACT-25', 'Waterproofing and quality inspections', 'testingHandover', 'R. Karthik', 'QA / Handover', '2026-11-16', '2026-11-23', 0, 100, 0, 150000, 0, 'pending', 'pending'),
('PRJ-001', 26, 'ACT-26', 'Snag-list preparation and rectification', 'testingHandover', 'R. Karthik', 'QA / Handover', '2026-11-23', '2026-11-30', 0, 100, 0, 150000, 0, 'pending', 'pending'),
('PRJ-001', 27, 'ACT-27', 'Final cleaning and customer walkthrough', 'testingHandover', 'R. Karthik', 'QA / Handover', '2026-11-30', '2026-12-07', 0, 100, 0, 150000, 0, 'pending', 'pending'),
('PRJ-001', 28, 'ACT-28', 'Applicable completion / occupancy documentation', 'testingHandover', 'R. Karthik', 'QA / Handover', '2026-12-07', '2026-12-14', 0, 100, 0, 150000, 0, 'pending', 'pending'),
('PRJ-001', 29, 'ACT-29', 'Handover of keys, drawings, warranties and manuals', 'testingHandover', 'R. Karthik', 'QA / Handover', '2026-12-14', '2026-12-21', 0, 100, 0, 150000, 0, 'pending', 'pending'),
('PRJ-001', 30, 'ACT-30', 'Final billing, no-dues and project closure', 'testingHandover', 'R. Karthik', 'QA / Handover', '2026-12-21', '2026-12-28', 0, 100, 0, 150000, 0, 'pending', 'pending')
ON CONFLICT (project_id, stage_number) DO NOTHING;

-- 5. MATERIALS, GRN, ISSUES & LABOUR
INSERT INTO material_plans (project_id, material, unit, planned_qty, issued_qty, actual_qty, wastage_qty, return_qty, estimated_rate, actual_rate) VALUES
('PRJ-001','Cement','Bags',1800,900,1100,25,0,350,365),
('PRJ-001','TMT Steel','Tons',12,7,8,0.3,0,58000,60500),
('PRJ-001','M-Sand','m³',140,90,100,4,0,1600,1700),
('PRJ-001','Bricks / Blocks','Nos',25000,14000,16000,300,0,8,8);

INSERT INTO goods_receipt_notes (id, po_id, project_id, vendor, material, received_qty, unit, challan_no, remarks) VALUES
('GRN-001','PO-2026-044','PRJ-001','S. R. Traders','TMT Steel',2,'Tons','CH-8841','Received in good condition')
ON CONFLICT (id) DO NOTHING;

INSERT INTO material_issues (id, project_id, stage_number, material, quantity, unit, issued_to, remarks) VALUES
('ISS-001','PRJ-001',12,'Cement',220,'Bags','R. Karthik','Slab casting stage 12'),
('ISS-002','PRJ-001',11,'TMT Steel',3.5,'Tons','R. Karthik','Plinth beam reinforcement')
ON CONFLICT (id) DO NOTHING;

INSERT INTO labour_records (id, project_id, stage_number, trade, worker_count, contractor) VALUES
('LAB-001','PRJ-001',12,'Mason / Helper',18,'Kovai Civil Subcontractors'),
('LAB-002','PRJ-001',12,'Bar Bender',6,'Sree Steel Works')
ON CONFLICT (id) DO NOTHING;

-- 6. COST & FINANCIAL CLOSURE
INSERT INTO project_cost_items (project_id, category, estimated_cost, actual_cost) VALUES
('PRJ-001','Material',1650000,1740000),
('PRJ-001','Labour',850000,880000),
('PRJ-001','Equipment',180000,175000),
('PRJ-001','Subcontract',420000,430000),
('PRJ-001','Transport',90000,96000),
('PRJ-001','Statutory',120000,120000);

INSERT INTO variation_costs (id, project_id, description, amount, approved) VALUES
('VAR-001-PRJ-001','PRJ-001','Extra foundation reinforcement & drainage modification',245000,TRUE)
ON CONFLICT (id) DO NOTHING;

INSERT INTO project_financial_closure (project_id, original_contract_value, revised_contract_value, customer_receipts, supplier_dues, subcontractor_dues) VALUES
('PRJ-001',4250000,4495000,2800000,420000,180000),
('PRJ-004',3900000,3900000,3900000,0,0)
ON CONFLICT (project_id) DO NOTHING;

INSERT INTO finance_transactions (project_id, title, note, amount, is_income, created_by) VALUES
('PRJ-001','Client Payment','Kalapatti Milestone 2',500000,TRUE,'USR-006'),
('PRJ-001','Material Purchase','Cement & Steel',175000,FALSE,'USR-006');

-- 7. QUALITY, SAFETY, SNAGS & HANDOVER
INSERT INTO cube_test_reports (id, project_id, stage_number, mix_grade, slump_mm, strength_7_day, strength_28_day, tested_by, remarks) VALUES
('CUBE-001','PRJ-001',12,'M25',95,18.2,29.4,'R. Karthik','Cube samples from slab batch 3')
ON CONFLICT (id) DO NOTHING;

INSERT INTO material_test_certificates (id, project_id, material, batch_no, certificate_no, supplier, test_result) VALUES
('CERT-001','PRJ-001','TMT Steel Fe500D','B-8841','MTC-2026-441','S. R. Traders','PASS')
ON CONFLICT (id) DO NOTHING;

INSERT INTO leak_test_records (id, project_id, stage_number, area, method, passed, tested_by, remarks) VALUES
('LEAK-001','PRJ-004',14,'Terrace waterproofing','Ponding test 24h',TRUE,'R. Karthik','No seepage observed')
ON CONFLICT (id) DO NOTHING;

INSERT INTO safety_incidents (id, project_id, stage_number, severity, description, corrective_action, reported_by) VALUES
('INC-001','PRJ-001',12,'Low','Loose scaffolding plank observed near slab edge','Plank refixed and tool-box talk conducted','R. Karthik')
ON CONFLICT (id) DO NOTHING;

INSERT INTO snag_items (id, project_id, stage_number, location, description, severity, status, rectification_photo, closed_by, closed_on) VALUES
('SNG-001','PRJ-001',20,'Master Bedroom – North Wall','Paint touch-up needed near switchboard','Minor','open',NULL,NULL,NULL),
('SNG-002','PRJ-004',18,'Living Room Tile Skirting','Hollow tile sound near door frame','Medium','closed','snag_002_fixed.jpg','R. Karthik','2026-09-15')
ON CONFLICT (id) DO NOTHING;

INSERT INTO handover_checklists (project_id, final_inspection_done, final_cleaning_done, as_built_drawings_handed_over, occupancy_certificate_provided, warranties_and_manuals_handed_over, key_handover_acknowledged, customer_feedback_received, closure_approved_by_md, customer_feedback, md_remarks, closed_on) VALUES
('PRJ-004', TRUE, TRUE, TRUE, TRUE, TRUE, TRUE, TRUE, TRUE, 'Very satisfied with the finish and timely handover.', 'Approved by MD', '2026-09-30 18:00:00')
ON CONFLICT (project_id) DO NOTHING;

-- 8. APPROVALS, NOTIFICATIONS, TASKS & AUDIT
INSERT INTO approval_requests (id, sender_id, sender_name, sender_role, title, message, amount, attachments, status) VALUES
('APR-001','USR-006','K. Arun','Finance Officer','High-Value Cement & Steel PO','Requesting MD authorization for PO-2026-045 (Cement 500 Bags ₹1,75,000) and steel replenishment.',175000,'{PO-2026-045_Quotation.pdf,Cement_Bill_Estimate.jpg}','PENDING'),
('APR-002','USR-003','S. Prakash','Project Manager','Kalapatti BOQ Variation & Extra Foundation Work','Client requested additional foundation reinforcement and drainage modification at Kalapatti.',245000,'{Kalapatti_Variation_BOQ.pdf}','PENDING')
ON CONFLICT (id) DO NOTHING;

INSERT INTO notifications (user_role, title, body, time_label, kind, priority) VALUES
('client','Site Update','Slab work completed at Kalapatti.','Today','milestone','normal'),
('client','Payment Reminder','Next milestone invoice due.','Yesterday','approval','high'),
('managingDirector','High-Value Approval','PO-2026-045 Cement ₹1,75,000 awaiting approval.','10m ago','approval','high'),
('managingDirector','Monthly Summary','Portfolio report is ready.','Today','task','normal'),
('projectManager','Site Report Submitted','SR-003 needs verification.','30m ago','approval','high'),
('projectManager','Material Request','PR-026 raised for Cement.','1h ago','task','normal'),
('siteEngineer','Welcome','Signed in to KNR Dream Homes ERP.','Today','task','normal'),
('financeOfficer','Welcome','Signed in to KNR Dream Homes ERP.','Today','task','normal'),
('storePurchaseOfficer','Welcome','Signed in to KNR Dream Homes ERP.','Today','task','normal'),
('hrAdmin','Welcome','Signed in to KNR Dream Homes ERP.','Today','task','normal'),
('trainee','Welcome','Signed in to KNR Dream Homes ERP.','Today','task','normal');

INSERT INTO tasks (title, project, due_date, assigned_to, created_by) VALUES
('Review Kalapatti site progress','KNR Residence – Kalapatti','2026-12-15','USR-003','USR-002'),
('Call Suresh Kumar','CRM','2026-12-16','USR-003','USR-002'),
('Approve cement purchase request','Purchase','2026-12-16','USR-002','USR-006'),
('Submit Peelamedu BOQ revision','KNR Residency – Peelamedu','2026-12-18','USR-003','USR-002');

INSERT INTO audit_logs (id, user_id, actor_name, action, detail) VALUES
('AUD-0001','USR-002','Rahul R','login','Initial demo session logged in'),
('AUD-0002','USR-004','R. Karthik','login','Site Engineer logged in')
ON CONFLICT (id) DO NOTHING;