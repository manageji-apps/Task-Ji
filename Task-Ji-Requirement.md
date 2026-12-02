# Task Management System (Task-Ji)

Short name: **Task Ji** - "Ji" stands for *Management System*, so Task-Ji is a Task Management System.
Platform: offline-first Flutter apps (Android mobile, Windows desktop) with a local SQLite database on every device.
Central copy: a Google Sheet reached through a Google Apps Script web app (same architecture as Church-Ji).

## Organization and user setup

- One **organization** per installation. The hierarchy is: **Task-Ji > Organization > Admin > Users**.
- One primary admin per organization. The admin enters the organization name, uploads the logo and manages users.
- Each organization has completely isolated data. Another organization's admin or users must never see this organization's tasks, teams or users.
- Departments / teams, locations and projects are created by the admin (or by a user role allowed to).
- Admin account is the owner of the organization's Google Sheet web-app URL and the organization (invite) code.
- Store every record in the local database first, on admin and user devices. Sync when the internet is on.

## Authentication (same as Church-Ji)

1. **Admin, once:** installs the app, chooses **I am the admin**, enters mobile number, name, organization name and the Google Sheet web-app URL (an in-app setup guide has a *Copy script* button). The organization is created and an **invite code** is shown under Users.
2. **Team member:** chooses **I am a user**, enters mobile number, name and the invite code, then taps **Request access**.
3. **Approval:** the admin opens **Users & roles**, approves the device, and (optionally) gives roles. Login is a one-time activity: after approval the app opens straight in.
4. No passwords. Each approved device keeps a secret token; the sheet stores only its hash. Remember the device, refresh the token, never ask for login every time.
5. Admin can:
   - Approve or reject access requests
   - Give one or more roles to a person
   - Disable an account (role ended)
   - Revoke user access / force logout on all devices
   - Recover the organization on a new device with the admin key

## Roles

| Role | Typical access |
|---|---|
| Admin | Whole organization, users, roles, settings, backup, audit log |
| Manager / Team Lead | Create and assign tasks, see and approve the team's tasks, team reports |
| Team Member | Own tasks and tasks of teams they belong to; update status, comment, log time |
| Approver | Approve or reject tasks / completion requests |
| Viewer / Auditor | Read-only dashboards and reports |

The role matrix is enforced in the app and again in the Google Apps Script backend: a device never receives data its roles may not read.

## Task Management

- Task ID (auto, such as TSK-2026-0001) and title
- Description
- Project / category / tags
- Priority: Low, Medium, High, Urgent
- Status: New, Assigned, In Progress, On Hold, Waiting for Approval, Completed, Cancelled
- Assigned to (one or many) and created by
- Start date, due date and completion date
- Estimated and actual hours (time log)
- Progress percentage
- Sub-tasks and checklist items
- Dependencies (task B cannot start until task A is completed)
- Recurring tasks: daily, weekly, monthly, custom
- Comments and @mentions
- Attachments (small files or links)
- Reminders

## Task due-date alerts and colour coding

The alert period is configurable by the administrator (1, 2, 3, 7 days; default 2 days).

| Status | Rule | Colour |
|---|---|---|
| Overdue | Due date has passed and not completed | Light red |
| Due soon | Due within the alert period | Orange |
| On track | More than the alert period remaining | Green |
| Completed | Done | Grey / blue |

Additional features:

- Daily summary notification (tasks due today and overdue).
- Push notifications for assignment, comment, approval and due date.
- Overdue tasks report.
- Filter by due date.
- Escalation of long-overdue tasks to the manager.
- Task status change history.

## Views

- My Tasks (today, this week, upcoming, overdue)
- Team tasks
- Kanban board (New / In Progress / Waiting / Done)
- List view with sort and filters
- Calendar view

## Approval workflow

- Optional approval before a task is closed, or for tasks above a priority.
- Request, approve, reject (with reason), send back.
- Full approval history on every task.

## Offline database synchronization

| Component | Description |
|---|---|
| Mobile / Desktop application | Admin and user devices |
| Local Database | SQLite - all records available without internet |
| Sync Engine | Background synchronization when the internet is available |
| Central copy | Google Sheet through the Apps Script web app |

### Synchronization features

1. Save every new record locally first.
2. Automatically sync when the internet becomes available.
3. Show the pending synchronization count.
4. Show the last successful sync date and time.
5. Retry failed synchronization automatically.
6. Support multiple devices per user.
7. Sync changes across all approved organization devices by the organization code.
8. Prevent duplicate records.
9. Handle simultaneous updates from different devices.
10. Provide a manual **Sync Now** option.

**Very important:** implement conflict resolution. If two users edit the same task offline, the application must detect the conflict rather than silently overwrite one person's changes.

Maintain a synchronization queue with unique record IDs, version numbers, timestamps and deletion markers (soft deletes).

## Backup and restore

| Feature | Description |
|---|---|
| Export all | Export complete organization data |
| Import | Import a previously exported backup |
| Scheduled backup | Automatic backup |
| Manual backup | User can create a backup anytime |
| Restore | Restore from backup |
| Backup history | Date, size and status |
| Backup verification | Check integrity before restoration |

### Rules

- Encrypted backup files.
- Password-protected exports.
- Include only text.
- Export metadata and record relationships.
- Validate imported data before applying it.
- Never overwrite existing records without confirmation.

## Dashboard

Give Admin, Manager and Team Member different dashboards.

- Tasks by status, priority and team
- Overdue and due-today counts
- Completion rate and trend
- Workload per person
- Upcoming deadlines

**Quick actions**

- Add task
- My tasks
- Assign / reassign task
- Pending approvals
- Manage users
- Reports
- Backup and restore

## Reports and export

- Task summary, overdue tasks, completed tasks, workload, time spent, team performance
- Date-range filter
- Export to **Excel, PDF and CSV**

## Burger menu

- Profile
- Settings
- Notifications
- Synchronization Status
- Backup / Restore
- Privacy & Security
- Help & Support
- About App
- Logout

## Common features (shared across all Ji apps)

| Priority | Feature | Description |
|---|---|---|
| High | User authentication and role management | As described above |
| High | Audit logs | Track who created, edited or deleted records |
| High | Offline support | Local SQLite database, sync when online |
| High | Notifications and reminders | Daily and push notifications |
| Medium | Dashboard and reporting | Role-based dashboards |
| Medium | Document and file attachments | Links and small files |
| Medium | Approval workflows | Request, approve, reject |
| Medium | Export to Excel / PDF | Reports and backups |
| Medium | Multiple languages | English, Kannada, Tamil, Hindi, etc. |
| Medium | Dark mode | Better user experience |
| Later | Subscription and licensing management | Plan, user limit and expiry per organization |

## Search and filters

**Global search**

- Task title and ID
- Project / category
- Assignee
- Due date

**Filters**

- Status
- Priority
- Overdue / due soon
- Assigned to
- Team / project
- Date range

## Technology

| Item | Choice |
|---|---|
| Mobile application | Flutter (Android) |
| Desktop application | Flutter (Windows) |
| Local database | SQLite |
| Central database | Google Sheet (Apps Script web app) |
| Authentication | Mobile number + invite code with admin approval (as Church-Ji) |
