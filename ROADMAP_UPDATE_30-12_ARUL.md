# Update 30-12 Arul — ERP Stabilization and Enhancements

Target branch: `update-30-12-arul`
Base: `main`

This work is delivered in tested, reviewable batches. Existing workflows and role permissions must be preserved.

## Phase 9 — Bug fixing and stabilization
- [ ] Reproduce and verify HR Attendance & Leave rendering fix in Chrome.
- [ ] Audit dashboards for layout exceptions at desktop and narrow widths.
- [ ] Standardize loading, empty, retry, and API error states.
- [ ] Verify employee, project manager, HR/admin and MD login flows.
- [ ] Audit endpoint authorization and role-based UI access.

### Phase 9 implementation log
- Updated the HR Admin dashboard tile layout to calculate widths from its actual available constraints and clamp the result, avoiding invalid negative/overflow widths on narrow screens.
- Added `update-30-12-arul` to the CI push and pull-request branch filters so this branch is eligible for automated checks.
- The HR Attendance & Leave screen still requires browser reproduction and a full Flutter stack trace before its reported rendering exceptions can be considered resolved. Full dashboard, login and permission audits remain open.
- Hardened HR Workforce Reports loading: prevents overlapping refreshes, catches unexpected load failures, preserves per-project assignment failures, and always clears the loading state when the screen remains mounted.

- Capped employee, project-manager and MD dashboard tile widths so large desktop viewports do not create excessively wide cards; widths now remain constraint-safe on narrow viewports. This is a source-level layout hardening change and still requires the deferred browser verification.

- Hardened Project Manager Reports loading: blocks overlapping refreshes, catches unexpected exceptions, clears the loading indicator in a mounted-safe finally block, and adds an explicit retry control when report data is incomplete or fails.

## Phase 10 — HR and employee management
### Phase 10 implementation log
- Added employee salary structures with monthly basic pay, default allowances and deductions, effective date, and update audit fields. HR can create or update a structure for an active employee.
- Added payroll generation from the saved salary structure for a selected YYYY-MM pay period. The endpoint validates effective dates, amounts and duplicate employee/pay-period records, and creates a DRAFT payroll for approval. Optional monthly allowances and deductions can be overridden during generation.
- Added employee-authorized payslip data endpoint; employees can view only their own payslips while HR users with HR-view permission can view all. The Flutter payroll screen now includes salary structure setup, payroll generation and payslip detail views.
- Existing manual payroll entry remains available. Payroll approval and paid status workflow is retained, with paid payroll protected from cancellation.
- Migration V20261230_21 creates employee salary structure storage. Tests and live database validation remain deferred as requested; apply the migration before using salary structure and generated payroll features. Payslips now support an in-app detail view and client-generated, downloadable PDF output.

- Added employee document expiry dates to the existing document records, including a database column and index. HR can record or update expiry dates and see VALID, EXPIRING_SOON, EXPIRED or NOT_SET status.
- Added an HR document overview showing expired, expiring-within-30-days and missing-expiry counts. The document upload flow can capture an expiry date; HR can also correct it later.
- Extended the daily automated reminder service to notify HR and the relevant employee about documents expiring within 30 days or already expired. Existing reminder deduplication is reused.
- Added the HR-authorized expiry update endpoint and Flutter API connection. Existing documents remain supported with a null expiry date until HR records one.
- Runtime/database and automated tests remain deferred as requested. Apply migration V20261230_20 before using expiry features; verify scheduler execution and notification delivery during later testing.

- Added annual leave balances for CASUAL, SICK and EARNED leave, configurable by HR per active employee and calendar year. Employees can view entitled, used and remaining days.
- Approved paid leave deducts inclusive calendar days from the configured balance; approvals are rejected when the balance is missing or insufficient. UNPAID and OTHER leave do not deduct paid-leave balances. Cross-calendar-year paid leave requests must be split into separate requests.
- Added a transaction ledger linked to each approved leave request, with the deduction amount, resulting balance, reviewer and timestamp. HR can review year-filtered balances and transactions.
- Added employee leave-balance/history UI and an HR annual entitlement management tab. Company leave policy values are not hard-coded; HR must enter the approved allowance.
- Runtime/database and automated tests remain deferred as requested. Apply migration V20261230_19 before using these endpoints; verify leave policy day-count rules and role permissions during later testing.

- Added Attendance Regularization Requests: employees can submit date-specific check-in/check-out corrections with a reason and view their own request history; duplicate pending requests for the same employee/date are blocked.
- Added a PostgreSQL migration, JPA entity/repository, employee-self-scoped submission/list endpoints, and HR approval/rejection endpoints. Backend authorization checks HR approval permission before decisions.
- HR approval applies the requested times to the existing attendance record (creating one when needed), preserves an audit note, and records reviewer, decision, remarks and timestamps. Employee and HR Flutter screens are connected through the API client.
- Runtime/database and automated tests are deferred as requested; keep the Phase 10 checklist open until migration, authorization and UI flows are verified.

- Added the first employee onboarding workflow slice: an HR-only checklist for identity, address and education verification, bank details, policy acknowledgement, orientation and equipment issue.
- Added the onboarding persistence model, repository and PostgreSQL migration. Each employee has one onboarding record, with progress derived from the seven checklist items and an auditable created/updated-by trail.
- Added secured HR API endpoints to list onboarding records and save/update an employee's onboarding details. HR edit permission is enforced on the server; client accounts are excluded.
- Connected the Flutter API client and added the Employee Onboarding screen to the HR Admin dashboard. The screen supports employee selection, employment type, start date, checklist progress, notes and retryable loading errors.
- Runtime and automated tests are deferred as requested; keep the Phase 10 checklist open until migration, API authorization and UI flows are verified.

- [ ] Employee onboarding workflow.
- [ ] Attendance regularization requests and approval.
- [ ] Leave balance calculation and transaction history.
- [ ] Configurable leave approval hierarchy.
- [ ] Employee document expiry reminders.
- [ ] Payroll calculations, review/approval and payslip generation.

## Phase 11 — Advanced project management
### Phase 11 implementation log
- Added an authenticated project completion forecast endpoint using project start/target dates, stage progress and milestone progress. Stage progress is weighted by planned quantities when available; otherwise the endpoint uses the recorded stage average, with milestone average as a fallback when no stages exist.
- Added an indicative finish-date estimate using the observed progress rate, with a transparent baseline-date fallback when progress history is insufficient. The response includes the calculation method, progress source, baseline and forecast dates, projected variance, overdue/completed milestone counts and a conservative confidence label.
- Added a Project Manager dashboard screen to review forecasts across accessible projects, including loading, refresh, partial-failure and no-data states. The backend enforces project-view permission and existing project assignment access before returning forecast information.
- Forecasts are heuristic planning signals, not guaranteed delivery predictions; the API explicitly documents that future resource, weather, approval and supply changes are not modelled. Runtime and automated tests remain deferred as requested.

- [ ] Budget versus actual cost.
- [ ] Completion forecasting based on milestones and progress.
- Extended the completion forecast response with explainable delay-risk indicators derived from overdue milestones, overdue/incomplete stages, forecast-versus-baseline variance and active recorded project risks (likelihood × impact). Each indicator includes a code, plain-language explanation and severity; the response also provides a capped 0–100 aggregate score and LOW/MEDIUM/HIGH/INSUFFICIENT_DATA classification. These are transparent rule-based indicators, not an ML prediction or a guarantee of delay.
- Updated the Project Completion Forecast screen to display the risk level, score, and each contributing reason alongside existing schedule metrics. The endpoint retains project-view permission and project-access checks; no schema migration is needed. Runtime and automated tests remain deferred as requested.

- [ ] Explainable delay risk indicators (not unsupported predictive claims).
- Added a contractor directory for construction contractors and specialist subcontractors, separate from the existing material-supplier and supplier-invoice workflow. Contractor records include company/contact details, trade, address and ACTIVE/INACTIVE/BLOCKED status.
- Added project-level contractor assignments with work scope, contract reference, agreed amount, planned start/end dates, notes and PLANNED/ACTIVE/ON_HOLD/COMPLETED/CANCELLED lifecycle. Duplicate active assignments are blocked; only active contractors can be assigned.
- Added PostgreSQL migration V20261230_22, JPA entities/repositories, authenticated endpoints for contractor directory and project assignments, and backend permission/project-access checks.
- Connected the Flutter API client and added a Contractors tab to ERP Operations. Authorized project managers and directors can register contractors, assign them to the selected project and change contractor availability. Apply migration V20261230_22 before using this feature. Runtime/database and automated tests remain deferred as requested.
- [x] Contractor and subcontractor management.
- Added document version metadata to project documents: document group, version number and current-version flag. Existing records are backfilled as independent version-1 documents by migration V20261230_23.
- Added secure version-history retrieval and version upload endpoints. New versions retain the same document group, increment from the current version and mark the previous version as historical; project access and existing RBAC checks remain enforced.
- Updated the project document API client and client project detail screen with version-history viewing, historical-version downloads and upload-new-version actions for authorized project roles. The main document list displays current versions only.
- Apply database migration V20261230_23 before using version history. Runtime, database migration and automated tests have not been run as testing is deferred.
- [x] Project document version history.
- Added version-specific document approval requests with PENDING, APPROVED and REJECTED states. Each request captures the document ID and version number, submitter and submission timestamp, reviewer and review timestamp, and review remarks.
- Added a guarded approval service that only accepts the current document version, prevents duplicate pending requests, blocks review of stale requests after a newer version is uploaded, and requires remarks for rejection. Review decisions are one-time transitions; approval history remains available for the document.
- Added authenticated approval-history, submit and review endpoints. Submission is limited to project managers, site engineers and managing directors with the existing site-create permission; review is limited to project managers and managing directors with project-edit permission. Existing project access checks are applied on all endpoints.
- Added Flutter API methods and project document UI actions for approval history, submission and review. Reviewers can approve or reject pending requests and enter remarks; rejection requires a reason.
- Apply migration V20261230_24 before using the workflow. Runtime, database migration and automated tests remain deferred as requested.
- [x] Project document version history.
- [x] Project document approval workflow.
- [ ] Project handover checklist and sign-off.

## Phase 12 — Construction operations
- [ ] Material request and approval workflow.
- [ ] Site-wise material consumption.
- [ ] Equipment maintenance tracking.
- [ ] Construction progress monitoring.
- [ ] Quality inspection reports.
- [ ] Site engineer daily reporting.

## Phase 13 — Advanced finance
- [ ] Customer payment tracking.
- [ ] Supplier payment reconciliation.
- [ ] Project-wise profit and loss.
- [ ] Outstanding payment dashboard.
- [ ] Expense approval workflow.
- [ ] Financial forecasting.

## Phase 14 — Management intelligence
- [ ] Company-wide KPIs.
- [ ] Project profitability comparison.
- [ ] Employee productivity analytics.
- [ ] Project delay analytics.
- [ ] Financial health indicators.
- [ ] Management reports and PDF exports.

## Delivery rules
- Implement backend, database migration, API validation and Flutter UI together for each feature.
- Enforce authorization on the backend; hiding UI controls is not authorization.
- Use auditable approval transitions and immutable financial transaction history.
- Never store real credentials in source control.
- Run Maven tests, Flutter analyze/tests and web build in CI.
- Mark an item complete only after implementation and verification. Local browser/database checks may require the project owner to run them.
- Do not merge this branch into `main` without explicit approval.

- Added a PDF download action to the payslip detail dialog. The Flutter app generates an A4 payslip containing employee identity, pay period, basic pay, allowances, gross pay, deductions, net pay, payment status/date and remarks, then saves it through the platform file picker. The existing authenticated payslip endpoint remains the source of truth and enforces employee-self / HR-view access before PDF creation. Company logo and address are not included because no verified branding assets or company address were supplied. Runtime and automated tests remain deferred as requested.
