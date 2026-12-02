![Task Ji logo](Task-Ji-logo.png)

# Task Ji

**Task Management System**

Assign, track and review tasks across teams (approved sample requirement used as the template for all other apps).

Task Ji runs on **Android phones** and **Windows PCs**, keeps working **without internet**, and shares your organisation's data safely between everyone who uses it.

---

## Who is it for?

Everyone in your organisation gets a role, and sees only what that role needs.

| Role | What they can do |
|---|---|
| **Organisation Admin** | Everything: projects, tasks, approvals, users and reports. |
| **Manager / Team Lead** | Creates and assigns tasks, sees and approves the team's tasks, team reports. |
| **Team Member** | Sees and updates own tasks: status, checklist, comments, time log. |
| **Approver** | Approves or sends back tasks waiting for approval. |
| **Viewer / Auditor** | Read-only: tasks, dashboards and reports. |

---

## What you can manage

Task Ji has 5 main areas:

- **Projects / categories**
- **Tasks**
- **Sub-tasks / checklist**
- **Comments**
- **Time log**

### Projects / categories

**You record:** Project / category, Description, Status.
- **Status:** Active / On hold / Completed
- **Shows what belongs to it:** tasks, on the same screen.

### Tasks

**You record:** Title, Description, Project / category, Tags, Priority, Assigned to (name), Assigned to (mobile number), Start date, Due date, Estimated hours, Actual hours (from the time log), Progress %, Status, Cannot start before this task is completed, Repeat, Approval needed before closing and 3 more.
- **Priority:** Low / Medium / High / Urgent
- **Status:** New / Assigned / In Progress / On Hold / Waiting for Approval / Completed / Cancelled
- **Repeat:** None / Daily / Weekly / Monthly
- **Approval needed before closing:** No / Yes
- **Linked to:** project, task, so you pick them from a list instead of retyping.
- **Numbered automatically:** TSK-yyyy-nnn.
- **Colour-coded rows:** light red when overdue or expired, orange when due soon, green when fine.
- **Shows what belongs to it:** sub-tasks / checklist, comments, time log, on the same screen.
- **One-tap actions:** “Start”, “Put on hold”, “Complete”.
- **One-tap actions:** “Approve”, “Send back”. Available to: Organisation Admin, Manager / Team Lead, Approver.
- **One-tap actions:** “Cancel task”, “Reopen”. Available to: Organisation Admin, Manager / Team Lead.

### Sub-tasks / checklist

**You record:** Task, Item, Status.
- **Status:** Open / Done
- **Linked to:** task, so you pick them from a list instead of retyping.
- **Colour-coded rows:** light red when overdue or expired, orange when due soon, green when fine.
- **One-tap action:** “Done”.

### Comments

**You record:** Task, Comment (use @name to mention).
- **Linked to:** task, so you pick them from a list instead of retyping.

### Time log

**You record:** Task, Date, Hours, Note.
- **Linked to:** task, so you pick them from a list instead of retyping.

### Highlights

Beyond simple record keeping, Task Ji includes:

- Tasks TSK-yyyy-nnnn with projects.
- Priority.
- Assignee.
- Dates.
- Hours.
- Progress.
- Checklist (progress follows).
- Comments.
- Time log (actual hours).
- Dependencies.
- Repeating tasks.
- Approval before closing with send-back.
- Status history.
- My tasks and Kanban board.
- 7 reports.

---

## Alerts that tell you what needs attention

An alerts screen lists everything that needs attention (overdue items in light red, items due soon in orange). It is worked out on your own device, so it works offline too.

---

## Dashboard, search and reports

- **Dashboard:** the figures that matter at a glance, items that need attention, and shortcuts to every area.
- **Search:** one search box across everything you are allowed to see.
- **7 ready-made reports:**

  - Tasks
  - Overdue tasks
  - Tasks by status
  - Workload per person
  - Completion rate
  - Time log
  - Waiting for approval

  Choose a report and a period, view it on screen, or download it as **Excel, PDF or CSV**.

---

## Who can see and change what

*Edit* means the role can add and change records; *View* means read-only.

| Module | Organisation Admin | Manager / Team Lead | Team Member | Approver | Viewer / Auditor |
|---|---|---|---|---|---|
| Projects / categories | Edit | Edit | View | View | View |
| Tasks | Edit | Edit | Edit | Edit | View |
| Sub-tasks / checklist | Edit | Edit | Edit | Edit | View |
| Comments | Edit | Edit | Edit | Edit | View |
| Time log | Edit | Edit | Edit | Edit | View |

People can be assigned to specific teams, and then see only the records of the teams they belong to. This is checked on the device **and again** in the organisation's shared sheet, so hiding a screen is never the only protection.

---

## Works without internet

Every phone and PC keeps its own copy of your data. You can add and change records anywhere, with or without a connection. When the internet is available, the app shares changes with your organisation's **own Google Sheet**, which holds the shared copy. There is no other server and no subscription server to depend on.

If two people change the same record at the same time, the app shows both versions **side by side** and lets you choose which to keep. Nothing is overwritten silently.

---

## Signing in (no passwords to remember)

1. **The administrator sets up the organisation once.** Choose *I am the admin*, enter your mobile number, name and organisation name, and connect the organisation's own Google Sheet by pasting a small script (an in-app guide walks you through it, with a *Copy script* button). The organisation is created and an **invite code** is shown.
2. **Each team member asks for access.** Choose *I am a user*, enter your mobile number, name and the invite code, and tap *Request access*.
3. **The administrator approves** the request under *Users & roles* and gives the person one or more roles.
4. From then on the app **opens straight in**. Each approved device keeps its own secret key; the shared sheet stores only a fingerprint of it.

The administrator can approve or reject requests, change roles, disable a person who has left, sign everyone out of every device, and recover the organisation on a new phone or PC with the admin key.

---

## Backup, history and your data

- **Password-protected backups:** create an encrypted backup of everything on your device, store it wherever you like, and check that it can be restored.
- **Change history:** an audit log records who changed what, and when.
- **Your own logo and organisation name:** the administrator can set them in the app.
- **Your data is yours:** it lives on your devices and in your own Google Sheet.

---

## Where things stand today

The **Android app** and the **Windows app** are both built (27 Nov 2026) and have passed our automated checks of the screens, forms, reports and business rules, and of the permission rules in the shared sheet.

**What this means for you**

- The Android app is a ready-to-install file and the Windows app is a ready-to-run folder. Neither is in the Google Play Store or the Microsoft Store yet.
- We have not yet tried them on real devices in the field. If you would like to pilot it with your team, contact us.

**Not included yet**

- Push reminders
- Calendar view
- File attachments (link only)
- Automatic escalation of long-overdue tasks (report only)

---

## Frequently asked questions

**Do we need internet to use Task Ji?**  
No. Everything works offline. Internet is only needed to share changes between devices.

**Where is our data stored?**  
On each device, and in a Google Sheet that belongs to your organisation. We do not keep your data on our servers.

**Can several people use it at once?**  
Yes. Each person is approved by the administrator and given a role. Changes are shared when devices connect.

**What if someone leaves the organisation?**  
The administrator disables the account, and can sign that person out of every device.

**We have more than one team. Can each see its own records?**  
Yes. Assign people to a team and they see only that team's records.

**Can I take my data out?**  
Yes. Every report can be downloaded as Excel, PDF or CSV, and encrypted backups can be created at any time.

**Is there an iPhone version?**  
Not yet. Today there are Android and Windows apps.
