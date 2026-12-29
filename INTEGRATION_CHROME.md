# Flutter Web + Spring Boot + PostgreSQL integration (Chrome)

This branch targets Flutter Web running in Chrome on the same computer as the Spring Boot API.

## Local endpoints

- Flutter Web: the URL printed by `flutter run -d chrome` (normally `http://localhost:xxxxx`)
- Spring Boot API: `http://localhost:5000/api`
- Health check: `http://localhost:5000/api/health`

## 1. Prepare PostgreSQL

Create the database if it does not exist, then run the repository SQL files from the repository root:

```powershell
createdb -U postgres knr_erp_db
psql -U postgres -d knr_erp_db -f database/schema.sql
psql -U postgres -d knr_erp_db -f database/seed.sql
```

If the database or schema is already prepared, do not run destructive reset commands. Review the SQL scripts before applying them to a database containing important data.

## 2. Start Spring Boot

Open PowerShell:

```powershell
cd backend-java
$env:DB_URL = "jdbc:postgresql://localhost:5432/knr_erp_db"
$env:DB_USERNAME = "postgres"
$env:DB_PASSWORD = "YOUR_LOCAL_POSTGRES_PASSWORD"
$env:DEMO_OTP_ENABLED = "true"
$env:DEMO_OTP_CODE = "123456"
$env:CORS_ALLOWED_ORIGINS = "http://localhost:*,http://127.0.0.1:*"
$env:JWT_SECRET = "REPLACE_WITH_A_PRIVATE_RANDOM_SECRET_OF_AT_LEAST_32_CHARACTERS"
mvn spring-boot:run
```

Do not commit local passwords or JWT secrets. Keep demo OTP enabled only for local development; turn it off before deployment. With demo OTP enabled, the backend stores a hashed OTP and does not send an email. Email delivery remains available when demo mode is disabled.

Check database connectivity at `http://localhost:5000/api/health`. A successful response includes `"databaseStatus":"connected"`; a degraded response means the API cannot query PostgreSQL.

## 3. Start Flutter Web

In a second PowerShell window:

```powershell
cd app
flutter pub get
flutter run -d chrome --dart-define=API_BASE_URL=http://localhost:5000/api
```

The browser's developer console and Network tab can help diagnose CORS or HTTP errors. Both applications must use the same API port and base URL.

## 4. Current integrated scope

- Flutter API client: JSON requests, response/error handling, JWT token storage, auth and user endpoints.
- Employee and client login screens: Spring Boot login and server-verified OTP.
- OTP: fixed `123456` only when `DEMO_OTP_ENABLED=true`; no email is sent in this mode.
- MD user screen: fetches users from the API and creates users through the backend.
- Backend health endpoint: verifies PostgreSQL with a real `SELECT 1`.
- CORS: configurable local origins for Chrome development.
- User creation no longer emails a newly created user's raw password.

## 5. HR attendance and leave management

The HR module now includes employee attendance and leave request APIs and Flutter screens.

For a fresh database, the updated `database/schema.sql` creates the HR tables. For an existing database, apply the migration once from the repository root:

```powershell
psql -U postgres -d knr_erp_db -f database/migrations/V20261227_01__hr_attendance_leave.sql
```

The migration is a manual SQL migration; Spring Boot does not apply it automatically because Hibernate schema generation is disabled.

Available authenticated endpoints:

- `GET /api/hr/attendance?date=YYYY-MM-DD` — HR attendance for a date (HR view permission).
- `POST /api/hr/attendance` — mark or update an employee's daily status (HR edit permission).
- `GET /api/hr/attendance/me?from=YYYY-MM-DD&to=YYYY-MM-DD` — signed-in employee's own attendance history.
- `GET /api/hr/leave-requests` — HR roles see all requests; other employee roles see only their own.
- `POST /api/hr/leave-requests` — submit a leave request for the signed-in employee.
- `PATCH /api/hr/leave-requests/{id}/decision` — HR approval or rejection.

The HR dashboard provides attendance marking and leave review. Employee dashboards provide My Leave Requests and personal attendance history. HR Admin can approve or reject requests; a reason is mandatory for rejection.

This initial module does not calculate leave balances, payroll, salary slips, overtime, biometric attendance, or automatic attendance from approved leave. Those require separate business rules and source data.

## 6. Validation still required on the developer machine

Run:

```powershell
# Backend
cd backend-java
mvn clean test

# Flutter
cd ..\app
flutter analyze
flutter test
```

Then manually test login, OTP, user listing and user creation against your local PostgreSQL database. This branch has not been run against your local database from this environment. Other ERP modules still need their Flutter screens connected to the existing backend endpoints before the entire ERP can be described as fully integrated.

## 7. ERP module API client coverage added

The Flutter `ApiClient` now exposes authenticated request methods for the backend routes that already exist in this repository:

- Projects: list, detail, create, update, stage reads/updates, and user assignment.
- Tasks: list, create, and completion status.
- Finance: transactions, project cost items, variations, and financial closure.
- Materials: plans, goods receipt notes, material issues, and labour records.
- Approvals: list, create, and respond.
- Quality: cube tests, certificates, leak tests, incidents, snags, and handover.
- Notifications: list and mark read.
- Audit: list all permitted logs or the current user's logs.
- HR: daily attendance list and marking, employee attendance history, leave request submission, HR leave review and decisions.

These methods are API-client coverage, not proof that every existing Flutter screen is already wired to them. Some screens and AppState flows still use seeded/in-memory demo data. The current backend also does not expose a report controller or a hard-delete user endpoint; user deactivation is the safer existing alternative. Do not treat reports or full employee CRUD as complete until their backend and screen workflows are implemented.

## 8. Required verification before production use

Run `mvn clean test`, `flutter analyze`, and `flutter test` locally, then exercise each endpoint with a valid account and verify the resulting rows in PostgreSQL. This GitHub editing environment cannot access your local PostgreSQL instance or launch your Chrome app, so no runtime integration test is claimed here. Review request DTO fields, role permissions, and schema constraints against the forms before entering production data.

## 9. Employee role and permission management

The MD user screen now supports changing an employee's role and viewing the permission set associated with that role.

Authenticated endpoints:

- `PATCH /api/users/{id}/role` with `{"role":"siteEngineer"}` — updates a user's role after backend authorization.
- `GET /api/users/{id}/permissions` — returns the user's role and effective role-based module/action permissions.

Security rules:

- User creation and role changes validate the requested role against the actor's hierarchy on the backend; the Flutter dropdown is not the security boundary.
- The actor must have `users.edit` for role changes (and `users.create` for creation).
- Users cannot change their own role.
- An actor can only change users below their own hierarchy level and assign a role below their own level.
- The `superAdmin` role cannot be assigned through this endpoint.
- Role changes are audited.
- The JWT filter now reloads the user's current role and active status from PostgreSQL on each authenticated request. Role changes and deactivation therefore affect subsequent API requests without waiting for an old token's embedded role claim to expire.

Permission management is currently role-template based: the screen displays the permission matrix for the selected role. Per-user permission overrides and custom permission checkboxes are not implemented because the current database model has no permission-override storage. Project assignment removal is also not included in this role-management update.

## 10. Project assignment management

Project Manager can assign active employees or clients to a project, view the project's current assignments, and remove an assignment.

Authenticated endpoints:

- `GET /api/projects/{id}/assignments` — list current assignments; requires `projects.view`.
- `POST /api/projects/{id}/assignments` with `{"userId":"..." }` — assign a user; requires `projects.edit`.
- `DELETE /api/projects/{id}/assignments/{userId}` — remove an assignment; requires `projects.edit`.

The backend verifies that the project and user exist, rejects inactive users, prevents duplicate assignments, and blocks System Admin accounts from assignment. Adding or removing an assignment updates both `project_assignments` and the user's `assigned_project_ids` field in the same transaction. Actions are audited; new assignments generate a notification for the assigned user. No database migration is needed because the existing assignment table and user array support this workflow.

## 11. Employee projects and assigned work

The trainee and site-engineer assigned-work screens now use live backend data.

- `GET /api/projects/mine` returns only projects assigned to the authenticated user.
- `GET /api/projects` returns only assigned projects for Employee, Trainee, Site Engineer, and Client roles; finance, HR, Stock/Purchase, and management retain broader project visibility.
- Project detail, stage, document, and assignment reads verify membership for Employee, Trainee, Site Engineer, and Client roles. Finance, HR, Stock/Purchase, and management retain their existing broader project visibility.
- `GET /api/tasks` returns all tasks to Project Manager-level roles and only the signed-in user's assigned tasks to other roles.
- Assigned-work screens show project status, average stage progress, stage details, task deadlines, and completion state.
- Employees can mark their own assigned tasks complete or reopen them through `PATCH /api/tasks/{id}/done`; the backend checks task ownership.

The employee project scope is based on rows in `project_assignments`, not only the cached `assigned_project_ids` user field. The project membership check is enforced by Spring Boot and is not dependent on Flutter filtering.

The shared live assigned-work screen is connected to the Employee, Trainee, and Site Engineer dashboards. Other role-specific assigned-work placeholder screens still need to be connected. Task ownership is enforced for completion updates; Project Manager-level users retain the existing broader task-management access.

## 12. Employee profile and password management

The shared Edit Profile screen now saves supported profile fields to PostgreSQL through Spring Boot instead of updating only local Flutter state.

- `PUT /api/users/{id}` — authenticated users can update their own full name, mobile number, date of birth, home address, emergency contact number/address, and social links. The existing user-management permission remains required when an administrator edits another user's record.
- The response is mapped back into the signed-in Flutter user model so the updated values are reflected immediately.
- Email is displayed as read-only because changing an account email safely requires a separate verified-email workflow. Department, designation, role, and username are not editable in the self-service profile.
- `PATCH /api/users/{id}/password` — users may change only their own password by providing the current password and a new password. The backend verifies the current password with the configured password encoder, requires 8-128 characters containing at least one letter and one number, rejects reuse of the current password, stores only the encoded password hash, and writes an audit event. The endpoint never returns or logs password values.
- No database migration is required; the profile fields already exist on the users table.

Profile-photo upload is not enabled in this integration. Although the user model has a profile image URL field, this repository does not currently have a secure upload/storage service or configured object storage. The UI therefore does not pretend that a local photo selection has been saved. Email change and profile-photo storage remain separate integrations.


## 13. Employee attendance dashboard and HR monthly reports

- Employees can view their own attendance records for a selected calendar month from the My Leave Requests screen. The summary counts recorded PRESENT, ABSENT, HALF_DAY, and ON_LEAVE entries; it does not treat unrecorded dates as absences.
- The existing `GET /api/hr/attendance/me?from=YYYY-MM-DD&to=YYYY-MM-DD` endpoint remains scoped to the authenticated employee.
- HR users with `hr.view` can retrieve a date-range report through `GET /api/hr/attendance/report?from=YYYY-MM-DD&to=YYYY-MM-DD`. The endpoint validates the date range and returns recorded attendance rows ordered by date and employee ID.
- The HR Attendance & Leave screen now includes a Monthly Report tab with a selectable date range, totals by recorded status, distinct employee count, and employee-wise attendance records.
- No database migration is required. This feature uses the existing attendance_records table.
- The report currently summarizes recorded attendance only. It does not infer absences for dates without a record, calculate statutory working days, calculate leave balances, or export payroll-ready data.


## 14. Client portal project visibility

- The Client Dashboard now links to My Projects and the live Project Updates screen.
- My Projects calls the authenticated `GET /api/projects/mine` endpoint. The backend scopes this response to project assignment rows for the signed-in client.
- A client can open an assigned project to see its basic details, stage progress, and shared document metadata.
- Project stages are loaded from `GET /api/projects/{id}/stages`; document metadata is loaded from `GET /api/projects/{id}/documents`.
- The backend checks project membership before returning project details, stages, or document metadata. The client UI is read-only and does not expose project editing or stage update actions.
- This integration displays document names, categories, stage tags, and upload timestamps only. It does not claim that file contents are downloadable; a secure document storage/download service is a separate requirement.
- No database migration is required. Existing project assignments, stages, and project_documents records are reused.


## 15. Secure project documents and project communication

- Project documents can be uploaded by roles permitted to create site records (Project Manager, Site Engineer, Managing Director) through `POST /api/projects/{projectId}/documents/upload` using multipart form fields `file`, `category`, and optional `stageTag`.
- Accepted document extensions are PDF, PNG, JPG/JPEG, DOCX, and XLSX. Maximum file size is 20 MB. Files are stored under the configured `knr.upload.dir` directory (environment variable `UPLOAD_DIR`, default `./uploads`) in a project-specific folder with a generated storage key. The original filename is retained only as display/download metadata.
- Authenticated project members can download through `GET /api/projects/{projectId}/documents/{documentId}/download`. The endpoint verifies project membership, verifies that the document belongs to the requested project, and resolves only generated storage keys inside that project's storage directory. It does not redirect to arbitrary `file_url` values.
- The Flutter Web project detail screen now supports document download. Project Manager project cards and assigned-work project cards link to the shared document and message view. Users with upload permission also see the upload action.
- Project communication is available through `GET /api/projects/{projectId}/messages` and `POST /api/projects/{projectId}/messages`. Messages are limited to 4,000 characters, include authenticated sender identity and role, and generate notifications for other assigned project members.
- The Client Project Detail screen now opens the project message thread. Client, Project Manager, Site Engineer, Managing Director, and assigned Employee/Trainee roles are allowed by the project portal controller; existing project membership checks remain in force for Employee, Trainee, Site Engineer and Client.
- Apply `database/migrations/V20261227_02__project_communication.sql` to an existing database before using project messages. The migration adds the `project_messages` table and its project/date index. No document-table migration is needed because `project_documents.file_url` stores the generated storage key.
- From the repository root, apply the migration with: `psql -U postgres -d knr_erp_db -f database/migrations/V20261227_02__project_communication.sql`. Run it once against the same database used by Spring Boot.
- Upload validation checks the allowed extension and the leading file signature for PDF, PNG, JPEG, DOCX, and XLSX. The backend also enforces the 20 MB limit. These checks are basic format validation, not antivirus scanning.
- Back up the configured upload directory together with PostgreSQL. Local disk storage is suitable for a single-server deployment; multi-instance/cloud deployments should move to shared object storage with private access and retention controls.
- Older document rows whose `file_url` values are external URLs are metadata-only in this secure-download flow; they must be migrated into the configured storage directory through an authorized upload before the download endpoint can serve them.


## 16. Project activity timeline

The project detail screen now includes a Project Activity Timeline. It reads the authenticated endpoint:

- `GET /api/projects/{projectId}/activity` — returns the latest 200 events for the requested project, newest first. The backend requires `projects.view` and applies the same project-membership check used by project detail and stage reads.

The backend records project-scoped events for:
- Project creation and changes to project details.
- Stage progress, inspection-status, and approval-status updates.
- Project document uploads.
- Project messages (the activity entry records that a message was posted; it does not copy the message text into the audit timeline).
- Project member assignment and removal.

Each entry stores the project ID, actor ID when available, actor name, actor role, event type, title, detail, and timestamp. Activity records are append-only through the application API; no edit or delete endpoint is exposed. The global `/api/audit` and `/api/audit/me` endpoints remain separate.

For an existing database, apply this migration once from the repository root:

```powershell
psql -U postgres -d knr_erp_db -f database/migrations/V20261227_03__project_activity_timeline.sql
```

For a fresh database, the updated `database/schema.sql` includes the activity table and index. Activity tracking begins after the migration and code are deployed; historical project events are not reconstructed from existing records. The endpoint returns at most 200 recent entries per project.


## 17. Task-to-project linking and project activity

Task creation requires a canonical project ID selected from the backend-loaded project list. The task description remains in the existing `project` text field for backward compatibility, while the new `project_id` column stores the real project relationship.

- `POST /api/tasks` requires project edit permission, a valid project ID, an assigned user, and an existing assignment connecting that user to the selected project.
- `GET /api/tasks` continues to return all tasks to Project Manager-level roles and only assigned tasks to other users.
- Task completion/reopening still checks assignee ownership or Project Manager-level access.
- Creating, completing, and reopening a linked task records a project activity event. Existing tasks without a project ID remain visible as legacy tasks but do not appear in a project's activity timeline.
- For an existing database, apply the migration once from the repository root:

```powershell
psql -U postgres -d knr_erp_db -f database/migrations/V20261227_04__task_project_link.sql
```

The migration adds a nullable project reference so historical tasks are not assigned to an assumed project. New task creation through the updated API requires a project link.


## 18. Task reassignment and deadline updates

Project Manager-level users can update an existing linked task through `PATCH /api/tasks/{id}` with `assignedTo` and `dueDate` (ISO `YYYY-MM-DD`). The backend requires project edit permission, verifies the actor's project access, and verifies that the new assignee is already assigned to that project. Reassignment and deadline changes are recorded in the project activity timeline and audit log. The new assignee receives a notification; the previous assignee is notified when the task moves to another employee. The current Flutter Project Manager task list provides an edit action for the employee ID and due date. Legacy tasks without `projectId` must first be linked to a project; this update endpoint will not guess their project.

## 19. Task comments and discussion

Task discussions are available from both the Project Manager task list and each employee's assigned-work task list. Open the discussion icon on a task to load the chronological thread and post a comment.

- `GET /api/tasks/{taskId}/comments` returns the task's comments in chronological order.
- `POST /api/tasks/{taskId}/comments` accepts a JSON body containing `message`. Comments must contain 1 to 4,000 characters after trimming.
- Each comment records the authenticated author's ID, name, role, message, and creation timestamp. The author identity is taken from the signed-in session; the client cannot impersonate another user.
- Access is limited to the task's assigned employee, task creator, or Project Manager-level users. The task must be linked to a project, and normal project-membership checks remain active for non-manager participants.
- The task assignee and creator receive a notification when another participant posts a comment. The author is not notified about their own comment.
- Posting a comment adds a generic `TASK_COMMENT_POSTED` project activity event. The actual comment text is not copied into the activity timeline.
- Comments are append-only through the API; no edit or delete endpoint is exposed.

For an existing database, apply this migration once from the repository root:

```powershell
psql -U postgres -d knr_erp_db -f database/migrations/V20261227_05__task_comments.sql
```

The updated `database/schema.sql` and backend schema include the table for fresh database setup. Existing task records are retained; discussions require a task linked to a project.

## 20. Task attachments and evidence upload

Task discussion now includes a Task Attachments section. Assigned employees, task creators, and project-manager-level users can upload and download task evidence from the discussion dialog.

- `GET /api/tasks/{taskId}/attachments` lists attachments newest first.
- `POST /api/tasks/{taskId}/attachments` accepts multipart form data with the field `file`.
- `GET /api/tasks/{taskId}/attachments/{attachmentId}/download` streams the file after verifying task and project access.
- Supported formats: PDF, PNG, JPG/JPEG, DOCX, XLSX. Maximum file size: 20 MB.
- The backend checks the extension and file signature, stores files under the configured upload directory in a project/task-specific folder, and uses a random storage key rather than the supplied filename.
- Attachment metadata stores the original display filename, uploader identity, project/task IDs, and upload timestamp. The file bytes are not stored in PostgreSQL.
- Uploads create a generic `TASK_ATTACHMENT_UPLOADED` project activity event and notify the task assignee and creator (excluding the uploader).
- There is no attachment delete endpoint in this integration. Uploaded files are retained until a separate authorized retention workflow is implemented. File signatures are checked against the allowed extensions, but uploads are not antivirus-scanned; use trusted files only until malware scanning is added.

For an existing database, apply this migration once from the repository root:

```powershell
psql -U postgres -d knr_erp_db -f database/migrations/V20261227_06__task_attachments.sql
```

The updated `database/schema.sql` and backend schema include the table for fresh database setup. Attachments require the task to be linked to a project. The current browser file picker is implemented for Flutter Web in Chrome.


## 21. Task approval workflow

Employees submit completed work using **Submit for Review** in My Assigned Tasks. A task is not marked complete until a Project Manager approves it.

- `POST /api/tasks/{taskId}/submit-review` — only the assigned employee can submit a linked task.
- `PATCH /api/tasks/{taskId}/review` with `{"decision":"APPROVED","remarks":"..." }` or `{"decision":"REJECTED","remarks":"..." }` — Project Manager-level roles can review submitted tasks.
- Rejection remarks are mandatory (maximum 2,000 characters); approval remarks are optional.
- Approval sets `done=true` and `approvalStatus=APPROVED`. Rejection sets `done=false` and `approvalStatus=REJECTED`; the employee can correct the work and resubmit.
- Submissions and decisions are recorded in the project activity timeline and audit log. The employee receives a notification of the decision.
- Employee completion cannot bypass review through the legacy `PATCH /api/tasks/{id}/done` endpoint. Project Manager-level users retain manual completion/reopen controls.

For an existing database, apply this migration once from the repository root:

```powershell
psql -U postgres -d knr_erp_db -f database/migrations/V20261227_07__task_approval_workflow.sql
```

The updated `database/schema.sql` includes these columns for fresh database setup. Existing completed tasks are initialized as approved; other existing tasks are initialized as not submitted.


## 22. Task progress tracking

Employees assigned to a linked task can post progress updates from My Assigned Tasks. Each update stores a percentage, optional note, author, and timestamp. The latest percentage is also stored on the task for quick dashboard display.

- GET /api/tasks/{taskId}/progress returns the latest 100 progress updates, newest first. Access is limited to the assigned employee and Project Manager-level users with project access.
- POST /api/tasks/{taskId}/progress accepts progressPercent (0-99) and an optional note. Notes are limited to 500 characters.
- Employees cannot set 100% directly. They must use Submit for Review; the task becomes 100% complete only after manager approval.
- Progress cannot be changed after submission for review or approval. Rejected tasks can receive new progress updates before resubmission.
- Each update is recorded in the project activity timeline and audit log. The task creator receives a notification when another employee updates progress.
- Progress history is append-only through the API; the latest 100 entries are shown.
- Apply database/migrations/V20261227_08__task_progress_tracking.sql once to an existing database:

  psql -U postgres -d knr_erp_db -f database/migrations/V20261227_08__task_progress_tracking.sql

The updated database/schema.sql and backend schema include the progress fields and history table for fresh database setup.

## 23. Task time tracking and employee worklogs

Employees can record daily hours against tasks assigned to them. Each worklog stores the task, project, employee identity, work date, hours, optional work summary, and creation timestamp. The employee task list includes a **Record work time** action and a task worklog history view. Project Manager task cards include a read-only worklog history action and a project labour-hour report grouped by employee and task.

Authenticated endpoints:

- `POST /api/tasks/{taskId}/worklogs` — the assigned employee records `workDate` (YYYY-MM-DD), `hours` (positive decimal up to 24), and optional `description` (up to 1,000 characters).
- `GET /api/tasks/{taskId}/worklogs` — returns task worklog entries and total hours; access is limited to the assigned employee, task creator, or Project Manager-level users with project access.
- `GET /api/worklogs/me?from=YYYY-MM-DD&to=YYYY-MM-DD` — returns the authenticated employee's own worklogs for the requested date range (defaults to the current month).
- `GET /api/projects/{projectId}/worklogs/report?from=YYYY-MM-DD&to=YYYY-MM-DD` — Project Manager-level users can view project entries, total hours, hours by employee, and hours by task. The date range is limited to one year.

The backend rejects future work dates, entries over 24 hours, daily totals over 24 hours per employee, worklogs against unlinked tasks, and entries after a task is submitted for review or approved. Worklogs are append-only; correction or deletion is not exposed in this integration. Recording a worklog creates a project activity event, an audit entry, and notifications to the task creator and Project Manager role.

For an existing database, apply this migration once from the repository root:

```powershell
psql -U postgres -d knr_erp_db -f database/migrations/V20261227_09__task_time_tracking_worklogs.sql
```

The updated `database/schema.sql` and backend schema include the table for fresh database setup. This integration records manually entered daily hours; it is not a live start/stop punch clock or payroll calculation. Employee timesheet approval is now implemented as a separate project-scoped workflow.

## 24. Employee performance dashboard

The Employee Work screen now provides **My Performance**, and the Project Manager task screen provides an **Employee Performance Dashboard**.

- `GET /api/performance/me?from=YYYY-MM-DD&to=YYYY-MM-DD` returns the signed-in user's task summary, current task progress, completed/pending/overdue/review counts, worklog hours for the selected date range, and the latest progress updates authored by that user.
- `GET /api/performance/employees?from=YYYY-MM-DD&to=YYYY-MM-DD` is restricted to Project Manager-level roles and returns a dashboard for active Employees, Trainees, and Site Engineers. Each employee summary includes task counts, overdue work, tasks awaiting review, average current task progress, worklog hours in the selected date range, assigned task details, and recent progress updates.
- The Project Manager overview shows employee count, completed and pending staff tasks, total recorded staff hours, and expandable employee cards with task-level details.
- The employee view shows the signed-in employee's own summary only. The endpoint derives the employee identity from the authenticated session; a caller cannot request another employee's private summary by changing an ID.
- The date range is limited to one year. It filters worklog hours; task status and average progress reflect current task state, not a historical snapshot as of the selected dates.
- Progress history displays up to the latest 10 updates from the employee's latest 50 authored updates. Worklog totals use existing task worklog records.
- No database migration is required. This integration reuses the tasks, task_progress_updates, task_worklogs, and users tables.

This dashboard is an operational workload and task-progress view. It is not a formal HR appraisal, payroll calculation, or automated employee ranking system. Task counts and logged hours should be interpreted in project context rather than as a standalone measure of employee quality.



## 25. Task dependencies and blocked-work control

Project Managers can define prerequisite relationships between tasks in the same project from the task card's **Manage task dependencies** action. Employees can open **View prerequisite tasks** to see which prerequisites are still waiting for approval.

- `GET /api/tasks/{taskId}/dependencies` returns the prerequisite list and whether the task is blocked.
- `POST /api/tasks/{taskId}/dependencies` accepts `{"dependsOnTaskId": 123}`. Only Project Manager-level roles can add dependencies.
- `DELETE /api/tasks/{taskId}/dependencies/{dependencyId}` removes a dependency and is restricted to Project Manager-level roles.
- `GET /api/projects/{projectId}/dependencies` returns the project's dependency edges and blocked-task count for Project Manager-level users.
- Both tasks must belong to the same linked project. Self-dependencies, duplicate links, and circular dependency chains are rejected.
- A prerequisite is complete only when it is approved through the task review workflow (`done=true` and `approvalStatus=APPROVED`). Progress percentage alone does not unblock dependent tasks.
- The backend blocks employee submission for review and manager approval while any prerequisite remains incomplete. The rule is enforced server-side.
- When a prerequisite is approved, assignees of dependent tasks are notified once all of that task's prerequisites are approved. If several prerequisites are approved at different times, the notification is sent when the final prerequisite becomes approved.
- Apply this migration once to an existing database from the repository root:

```powershell
psql -U postgres -d knr_erp_db -f database/migrations/V20261227_10__task_dependencies.sql
```

Fresh database setup includes the `task_dependencies` table in both schema files. This integration provides task-level prerequisite relationships; it does not yet calculate a critical path or display a Gantt chart.


## 26. Project milestone management

The Project Manager Projects screen now has a **Project milestones and Gantt timeline** action for each project. The milestone panel supports creation, editing, progress updates, target dates, and deletion.

Authenticated endpoints:

- `GET /api/projects/{projectId}/milestones` — list project milestones for users who can access the project.
- `POST /api/projects/{projectId}/milestones` — create a milestone; Project Manager-level role required. Body: `{"title":"Foundation complete","description":"...","targetDate":"2027-01-30","progress":0}`.
- `PUT /api/projects/{projectId}/milestones/{milestoneId}` — update title, description, target date, progress, or status; Project Manager-level role required.
- `DELETE /api/projects/{projectId}/milestones/{milestoneId}` — delete a milestone; Project Manager-level role required.

Milestone progress is constrained to 0–100. Status is OPEN, IN_PROGRESS, or COMPLETED; setting progress to 100 completes the milestone and records its completion date. Project access is checked on every endpoint, and milestone changes are added to the project activity history.

## 27. Task calendar and Gantt timeline

The same Project Timeline screen includes a monthly date picker with a daily agenda and a horizontal Gantt-style schedule. It combines task planned start/due dates, milestone target dates, task assignment, completion state, and task dependency edges.

- Task planned start dates are stored in `tasks.start_date`; existing due dates remain in `tasks.due_date`.
- `POST /api/tasks` accepts the task `startDate` field when creating a task.
- `PATCH /api/tasks/{id}` accepts `startDate` and `dueDate`; the backend rejects a start date later than the due date and notifies the assigned employee when the schedule changes.
- The Gantt rows provide a task schedule editor. Milestone target dates appear as milestone rows.
- The calendar agenda lists tasks scheduled across the selected date and milestones targeted for that date.
- Dependency links are displayed in the Gantt task details; blocked tasks are highlighted.

## 28. Database migration — milestones and task timeline

Apply this migration once to an existing PostgreSQL database from the repository root:

```powershell
psql -U postgres -d knr_erp_db -f database/migrations/V20261227_11__milestones_and_task_timeline.sql
```

Fresh database setup includes the milestone table and task start-date column in both schema files. Existing task records remain valid; their start date is initially NULL, and the Gantt view uses their due date as a one-day schedule marker until a planned start date is entered.

The Gantt view displays up to 365 days in one horizontal range and is a visual schedule, not a resource-loaded critical-path calculation. The calendar agenda and Gantt view use the project's current task and milestone dates; they do not create recurring events or external calendar invitations.


## Project Budget vs Actual and Cost Forecasting
- Project Managers can open the wallet icon on a project card to view approved budget, recorded actual cost, remaining budget, utilization, and cost-at-completion forecast. This is read-only for Project Managers.
- Finance Officers manage project cost categories and financial records from Project Finance.
- Forecast API: GET /api/finance/projects/{projectId}/budget-forecast
- Approved budget is the sum of project cost-item estimates plus approved BOQ variations. Pending variations are excluded. Actual cost is the sum of recorded actuals on those cost items.
- Forecasting uses actual cost divided by the elapsed fraction of the project schedule when valid start and target dates are available. If dates are unavailable or the project has not started, the forecast falls back to the greater of actual cost and approved budget.
- The forecast is an operational planning estimate. It does not replace approved accounting entries or reconcile transaction-ledger expenses automatically.
- Project Managers receive finance view permission only; existing finance create/edit permissions remain restricted to authorized finance roles.
- No database migration is required because this integration reuses project_cost_items, variation_costs, and projects schedule dates.


## Project Resource Allocation and Risk Management

The Project Manager Projects screen includes a **Resource allocation and project risks** action for each project.

### Resource allocation
- Add, edit, and remove project resource allocations for existing project team members.
- Each allocation records employee, allocation percentage (1–100), start date, end date, and notes.
- The backend checks date ranges and prevents an employee's overlapping allocations across projects from exceeding 100% in total.
- Resource changes are added to project activity and audit history; the employee receives a notification when a new allocation is created.
- APIs: GET/POST `/api/projects/{projectId}/resource-allocations`; PUT/DELETE `/api/projects/{projectId}/resource-allocations/{allocationId}`.

### Project risk register
- Record risk title, category, description, likelihood (1–5), impact (1–5), mitigation plan, owner, target date, and status.
- Risk score is calculated as likelihood × impact (1–25). Status values: OPEN, MITIGATING, RESOLVED, CLOSED.
- Create, edit, and delete operations are recorded in project activity and audit history. Assigned owners receive notifications.
- APIs: GET/POST `/api/projects/{projectId}/risks`; PUT/DELETE `/api/projects/{projectId}/risks/{riskId}`.

Both modules require project view access to read and project edit permission to modify. For an existing database, apply this migration once from the repository root:

```powershell
psql -U postgres -d knr_erp_db -f database/migrations/V20261228_12__resource_allocation_and_project_risks.sql
```

Fresh database setup includes both tables in `database/schema.sql` and `backend-java/src/main/resources/schema.sql`. Resource allocations are planning percentages, not attendance or payroll records. Risk scores are a prioritization aid and do not represent an automated safety assessment.


## 29. Employee timesheet approval and automated project reports

### Employee timesheet approval
- The Employee Work screen's **My Timesheet** dialog now lets an employee select a project and submit the displayed date period for manager review.
- `POST /api/timesheets/submit` accepts `projectId`, `from`, and `to` (ISO `YYYY-MM-DD`). A submission requires existing worklog entries for that employee, project, and period. Periods are limited to 32 days.
- `GET /api/timesheets/me` returns the employee's submission history.
- Project Managers can review submissions in the **Project report and timesheet approvals** screen opened from each Project Manager project card.
- `GET /api/projects/{projectId}/timesheets` lists submission history; `GET /api/projects/{projectId}/timesheets/pending` lists items awaiting review.
- `PATCH /api/timesheets/{timesheetId}/review` accepts `status` (`APPROVED` or `REJECTED`) and `remarks`. Rejection remarks are mandatory. The employee receives a notification for the decision.
- Worklog creation is blocked for dates covered by a submitted or approved timesheet. A rejected period is unlocked and can be corrected by adding further worklogs and resubmitting the same period.
- Timesheet decisions are recorded in the project activity timeline and audit log.

### Automated project report
- Project Managers can open **Project report and timesheet approvals** from a project card and use the Project report tab.
- `GET /api/projects/{projectId}/reports/summary?from=YYYY-MM-DD&to=YYYY-MM-DD` returns project task totals, completed/open/overdue task counts, average task progress, date-filtered worklog hours and employee breakdown, milestones, resource allocations, project risks, and finance transactions.
- Finance totals include approved transactions only and are limited to the selected date range. The report is an operational summary, not an audited financial statement. Worklog hours are manually entered by employees.
- The date range is limited to one year. Task and milestone status are current-state values; the selected date range filters worklogs and finance transactions, not historical task snapshots.

For an existing database, apply this migration once from the repository root:

```powershell
psql -U postgres -d knr_erp_db -f database/migrations/V20261228_13__timesheet_approval.sql
```

For a fresh database, both `database/schema.sql` and `backend-java/src/main/resources/schema.sql` include the `employee_timesheets` table. The migration is manual; Spring Boot does not apply it automatically. Do not rerun it if it has already been applied.


## 12. HR shift scheduling, payroll and employee documents

The HR Operations screen is available from the HR Admin dashboard and the employee dashboard.

For an existing database, apply this migration once from the repository root:

```powershell
psql -U postgres -d knr_erp_db -f database/migrations/V20261229_14__hr_shift_payroll_employee_documents.sql
```

Do not rerun a migration that has already been applied. Fresh database schema files also include the three HR tables.

### Shift scheduling
- `GET /api/hr/shifts?from=YYYY-MM-DD&to=YYYY-MM-DD` — HR Admin sees all shifts; employees see only their own.
- `POST /api/hr/shifts` — HR Admin assigns a dated shift to an active employee.
- `DELETE /api/hr/shifts/{id}` — HR Admin removes an assignment.
- Each employee can have one shift record per date. Date ranges are limited to 93 days.
- Start/end times and break minutes are stored per dated assignment. This version is date-based scheduling; it does not yet create recurring shift templates or automatically calculate attendance.

### Payroll records
- `GET /api/hr/payroll` — HR Admin sees all payroll records; employees see only their own.
- `POST /api/hr/payroll` — HR Admin creates a draft payroll record with basic pay, allowances and deductions.
- `PATCH /api/hr/payroll/{id}/status` — HR Admin moves a draft to approved and an approved record to paid (or cancels a record).
- Net pay is calculated by the backend as basic pay + allowances - deductions. Negative values and duplicate employee/pay-period records are rejected.
- This is payroll record management, not a statutory payroll engine. Tax, PF/ESI, overtime, payslip generation, bank transfer and statutory compliance calculations are not automated.

### Employee documents
- `GET /api/hr/documents` — HR Admin sees the document queue; employees see only their own documents.
- `POST /api/hr/documents` (multipart fields: `file`, `documentType`, optional HR-only `userId`) — uploads a document to private server storage.
- `GET /api/hr/documents/{id}/download` — downloads a document after ownership/HR authorization.
- `PATCH /api/hr/documents/{id}/review` — HR Admin marks a document VERIFIED, REJECTED or PENDING.
- Uploads use the existing secure storage service, which allows PDF, PNG, JPG, DOCX and XLSX files up to 20 MB and validates file signatures. Storage keys are not exposed in API responses.

HR Admin manages shifts and payroll and reviews documents. Employees can view their own schedule, payroll records and documents, and upload their own documents. Run `flutter pub get` after pulling this branch because the document upload screen uses the `file_picker` package.


## 13. ERP Operations and Analytics (10 integrations)

Apply the migration once from the repository root for an existing database:

```powershell
psql -U postgres -d knr_erp_db -f database/migrations/V20261229_15__erp_operations_finance_analytics.sql
```

The migrations add employee training, purchase requests, vendors, material consumption, equipment and maintenance, site inspections, supplier invoices, and an invoice payment ledger. Apply both in order for an existing database:

```powershell
psql -U postgres -d knr_erp_db -f database/migrations/V20261229_15__erp_operations_finance_analytics.sql
psql -U postgres -d knr_erp_db -f database/migrations/V20261229_16__supplier_invoice_payment_history.sql
```

The cash-flow, profitability and analytics views use the existing transaction, project and newly recorded operational data; they do not add forecast assumptions.

### API endpoints

| Integration | Endpoints |
|---|---|
| Employee training | `GET/POST /api/erp/training/courses`; `GET/POST /api/erp/training/assignments`; `PATCH /api/erp/training/assignments/{id}` |
| Purchase workflow | `GET/POST /api/erp/purchase-requests`; `PATCH /api/erp/purchase-requests/{id}/review`; `PATCH /api/erp/purchase-requests/{id}/status` |
| Vendors | `GET/POST /api/erp/vendors`; `PATCH /api/erp/vendors/{id}/status` |
| Material consumption | `GET/POST /api/erp/projects/{projectId}/consumption` |
| Equipment | `GET/POST /api/erp/equipment`; `GET/POST /api/erp/equipment/{id}/maintenance` |
| Site inspections | `GET/POST /api/erp/projects/{projectId}/inspections`; `PATCH /api/erp/inspections/{id}` |
| Supplier invoices | `GET/POST /api/erp/invoices`; `GET /api/erp/invoices/{id}/payments`; `PATCH /api/erp/invoices/{id}/payment` |
| Cash flow | `GET /api/erp/cash-flow?from=YYYY-MM-DD&to=YYYY-MM-DD` |
| Project profitability | `GET /api/erp/projects/{projectId}/profitability` |
| ERP analytics | `GET /api/erp/analytics` |

### Flutter

The `ErpOperationsHub` is linked from Employee, Trainee, HR Admin, Stock/Purchase, Site Engineer, Project Manager, Finance Officer and Managing Director dashboards. It uses the authenticated API client and project filter. Pull the branch, run `flutter pub get`, then run `flutter analyze` and test each role with a project assigned to that account.

### Workflow and calculation notes

- Purchase requests begin as SUBMITTED. Approvers can approve/reject; the purchasing role advances approved requests to ORDERED and RECEIVED.
- Material consumption is recorded independently from material issues and finance transactions. Do not count the same material cost twice in accounting.
- Equipment maintenance is a log against an equipment asset; it is not yet a booking/reservation calendar.
- Inspection records provide scheduling, findings, corrective actions and status; they do not replace signed statutory inspection certificates.
- Invoice payments are cumulative, cannot exceed the invoice amount, and are stored as individual payment-history entries. Cash-flow includes these payment entries. Do not also record the same invoice payment as a finance transaction.
- Cash flow totals approved finance transactions. Unpaid supplier invoices are displayed separately and are not counted as cash outflow.
- Profitability is an estimate: contract/revised contract value less approved finance outflows and separately recorded material consumption cost. If the same material cost is already included in finance outflows, avoid double counting.
- Analytics summarizes recorded module data; it is not an AI prediction engine.


## 14. Automated Alerts and Reminders

The backend now runs a scheduled in-app reminder job every day at 8:00 AM India Standard Time. It reuses the existing notifications table and notification screens; no external email/SMS provider or additional database migration is required.

Reminder coverage:
- Tasks assigned to employees that are overdue or due within two days.
- Supplier invoices that are overdue or due within three days, sent to Finance Officers.
- Site inspections due within two days, sent to the assigned inspector or Site Engineer role.
- Equipment maintenance due within seven days, sent to Site Engineers.
- Employee training assignments overdue or due within three days.
- Timesheets awaiting Project Manager review for more than 48 hours.
- Purchase requests awaiting Project Manager approval for more than 24 hours.

Identical reminders for the same recipient are deduplicated for 22 hours. High priority is used for overdue tasks, invoices and training; other reminders use normal priority. Reminders are in-app notifications, not push notifications, email or SMS.

Implementation:
- `backend-java/src/main/java/com/knrdreamhomes/erp/service/AutomatedReminderService.java`
- `NotificationRepository.java` contains deduplication queries.
- `KnrErpApplication.java` enables Spring scheduling.
- Scheduler cron: `0 0 8 * * *`, timezone `Asia/Kolkata`.

The scheduler runs only while the Spring Boot application is running. Ensure the production service remains available at the scheduled time. The first run is scheduled for the next 8:00 AM after application startup; no manual scheduler endpoint is exposed.
