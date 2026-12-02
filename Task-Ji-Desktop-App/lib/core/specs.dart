import 'package:flutter/material.dart';

import 'app_state.dart';
import 'db.dart';
import 'perms.dart';
import 'store.dart';
import 'util.dart';
import '../widgets.dart';

// ====================================================================== record types
const tUnit = 'unit'; // branch / department: the scope a person is assigned to
const tProject = 'project';
const tTask = 'task';
const tChecklist = 'checklist';
const tComment = 'comment';
const tTimelog = 'timelog';
const tAudit = 'audit';
const tSettings = 'settings';
const entityTypes = {tUnit, tProject, tTask, tChecklist, tComment, tTimelog, tAudit, tSettings};
/// Types where the newest write simply wins (no conflict dialog).
const lastWriterWinsTypes = {tAudit, tSettings};
/// Types that must reach a new device before the records that refer to them.
const syncFirstTypes = {tUnit, tProject, tTask};

// ====================================================================== field model
enum FT { text, multiline, number, money, date, time, choice, ref, multiref, flag, phone, email }

class Fld {
  final String key, label;
  final FT t;
  final List<String> opts;
  final String? ref; // record type this field points to
  final bool req;
  final String? hint;
  final String? def;
  const Fld(this.key, this.label, this.t, {this.opts = const [], this.ref, this.req = false, this.hint, this.def});
}

/// A one-tap workflow button on a record (Approve, Resolve, Check out ...): sets fields and saves.
class RecAction {
  final String label;
  final IconData icon;
  final Set<String>? roles; // null = anyone who may edit the record
  final bool Function(Rec) visible;
  final Map<String, dynamic> Function(Rec) apply;
  final String? confirm;
  const RecAction(this.label, this.icon, this.visible, this.apply, {this.roles, this.confirm});
}

/// Records of another type that point to this one (replies of a ticket, movements of an item ...), shown on the detail screen.
class ChildDef {
  final String type, refKey, label;
  const ChildDef(this.type, this.refKey, this.label);
}

typedef SpecBefore = Future<Map<String, dynamic>?> Function(Map<String, dynamic> data, Rec? existing);
typedef SpecAfter = Future<void> Function(Rec rec);

/// 0 = none, 1 = fine (green), 2 = soon (orange), 3 = overdue / expired (light red).
Color? alertTint(int level) => switch (level) { 3 => const Color(0xFFFFDADA), 2 => const Color(0xFFFFE8CC), 1 => const Color(0xFFDDF3E1), _ => null };
Color alertColor(int level) => switch (level) { 3 => const Color(0xFFE5484D), 2 => const Color(0xFFF08A24), _ => const Color(0xFF2EA66B) };

class Spec {
  final String type, title, plural;
  final IconData icon;
  final Color color;
  final List<Fld> fields;
  final String Function(Rec) titleOf;
  final String Function(Rec) subtitleOf;
  final String? statusKey; // field shown as a coloured chip
  final String? numberPrefix; // e.g. 'TKT' -> TKT-2026-001 in field `no`
  final String? dateKey; // used to sort
  final bool descending;
  final int Function(Rec)? alert; // colour coding of a row (see alertTint)
  final List<RecAction> actions;
  final List<ChildDef> children;
  final SpecBefore? beforeSave;
  final SpecAfter? afterSave;
  final int? alertRecent; // the Alerts screen only lists records of the last N days (history types)
  final String? privType; // (not used by the generated apps)
  final List<Fld> privFields;
  const Spec({
    required this.type, required this.title, required this.plural, required this.icon, required this.color, required this.fields,
    required this.titleOf, required this.subtitleOf, this.statusKey, this.numberPrefix, this.dateKey, this.descending = false,
    this.alert, this.actions = const [], this.children = const [], this.beforeSave, this.afterSave, this.alertRecent, this.privType, this.privFields = const [],
  });

  Fld? field(String k) {
    for (final f in [...fields, ...privFields]) {
      if (f.key == k) return f;
    }
    return null;
  }
}

String _s(Rec r, String k) => r.s(k);

/// 1234567.5 -> "12,34,567.50" (Indian digit grouping).
String money(num v) {
  final neg = v < 0;
  final parts = v.abs().toStringAsFixed(2).split('.');
  var i = parts[0];
  if (i.length > 3) {
    final last3 = i.substring(i.length - 3);
    var rest = i.substring(0, i.length - 3);
    final g = <String>[];
    while (rest.length > 2) {
      g.insert(0, rest.substring(rest.length - 2));
      rest = rest.substring(0, rest.length - 2);
    }
    if (rest.isNotEmpty) g.insert(0, rest);
    i = '${g.join(',')},$last3';
  }
  return '${neg ? '-' : ''}$i.${parts[1]}';
}

/// Colour of a status chip.
Color statusColor(String s) {
  const green = {'Active', 'Approved', 'Completed', 'Resolved', 'Closed', 'Done', 'Present', 'Received', 'Valid', 'Delivered', 'Paid', 'Available', 'Verified', 'Passed', 'Fixed'};
  const orange = {'Pending', 'Planned', 'Requested', 'Submitted', 'New', 'Open', 'In progress', 'In Progress', 'On hold', 'On Hold', 'Assigned', 'Waiting', 'Late', 'Half day', 'Draft', 'Scheduled', 'Due soon', 'Low stock'};
  const red = {'Rejected', 'Cancelled', 'Inactive', 'Absent', 'Overdue', 'Expired', 'Breached', 'Urgent', 'Failed', 'Out of stock', 'Suspended'};
  if (green.contains(s)) return const Color(0xFF2E9E5B);
  if (orange.contains(s)) return const Color(0xFFE08A00);
  if (red.contains(s)) return const Color(0xFFD64545);
  return const Color(0xFF3F7FEA);
}

double num_(Rec r, String k) => double.tryParse(r.s(k)) ?? 0;
String _joinNonEmpty(Iterable<String> a, [String sep = ' · ']) => a.where((x) => x.trim().isNotEmpty).join(sep);
int daysTo(String? date) {
  final d = parseDate(date);
  return d == null ? 99999 : d.difference(today()).inDays;
}
/// Light red when the date has passed, orange when it is within [soon] days, green otherwise (0 when there is no date).
int dateAlert(String? date, [int soon = 10]) {
  if (date == null || date.isEmpty) return 0;
  final n = daysTo(date);
  return n < 0 ? 3 : (n <= soon ? 2 : 1);
}

// ====================================================================== choices
const priorities = ['Low', 'Medium', 'High', 'Urgent'];
const taskStatuses = ['New', 'Assigned', 'In Progress', 'On Hold', 'Waiting for Approval', 'Completed', 'Cancelled'];
const recurrences = ['None', 'Daily', 'Weekly', 'Monthly'];
const yesNo = ['No', 'Yes'];
const approvalStates = ['None', 'Requested', 'Approved', 'Sent back'];
const projectStatuses = ['Active', 'On hold', 'Completed'];
const checkStatuses = ['Open', 'Done'];

final specUnit = Spec(
  type: tUnit, title: 'Team', plural: 'Teams', icon: Icons.apartment_rounded, color: const Color(0xFF8B6CF0),
  fields: const [
    Fld('name', 'Name', FT.text, req: true),
    Fld('code', 'Code', FT.text),
    Fld('address', 'Address / location', FT.multiline),
    Fld('head', 'Head / in-charge', FT.text),
  ],
  titleOf: (r) => _s(r, 'name'), subtitleOf: (r) => _joinNonEmpty([_s(r, 'code'), _s(r, 'head')]),
);

final specProject = Spec(
  type: tProject, title: 'Project', plural: 'Projects / categories', icon: Icons.folder_special_rounded, color: const Color(0xFF8B6CF0),
  fields: [
    Fld('name', 'Project / category', FT.text, req: true),
    Fld('description', 'Description', FT.text),
    Fld('status', 'Status', FT.choice, opts: projectStatuses, def: 'Active'),
  ],
  titleOf: (r) => r.s('name'),
  subtitleOf: (r) => _joinNonEmpty([r.s('description'), r.s('status')]),
  statusKey: 'status',
  children: [ChildDef(tTask, 'projectId', 'Tasks')],
);

final specTask = Spec(
  type: tTask, title: 'Task', plural: 'Tasks', icon: Icons.task_alt_rounded, color: const Color(0xFF2F6AE0),
  fields: [
    Fld('title', 'Title', FT.text, req: true),
    Fld('description', 'Description', FT.multiline),
    Fld('projectId', 'Project / category', FT.ref, ref: tProject),
    Fld('tags', 'Tags', FT.text),
    Fld('priority', 'Priority', FT.choice, opts: priorities, def: 'Medium'),
    Fld('assignedTo', 'Assigned to (name)', FT.text),
    Fld('assignedMobile', 'Assigned to (mobile number)', FT.phone, hint: 'Leave empty to keep the task for yourself'),
    Fld('startDate', 'Start date', FT.date),
    Fld('dueDate', 'Due date', FT.date),
    Fld('estHours', 'Estimated hours', FT.number),
    Fld('actualHours', 'Actual hours (from the time log)', FT.number),
    Fld('progress', 'Progress %', FT.number, def: '0'),
    Fld('status', 'Status', FT.choice, opts: taskStatuses, def: 'New'),
    Fld('dependsOn', 'Cannot start before this task is completed', FT.ref, ref: tTask),
    Fld('recurring', 'Repeat', FT.choice, opts: recurrences, def: 'None'),
    Fld('needsApproval', 'Approval needed before closing', FT.choice, opts: yesNo, def: 'No'),
    Fld('approvalStatus', 'Approval', FT.choice, opts: approvalStates, def: 'None'),
    Fld('approvalNote', 'Approval / send-back note', FT.text),
    Fld('link', 'Attachment link', FT.text),
    Fld('unitId', 'Team / branch', FT.ref, ref: tUnit),
  ],
  titleOf: (r) => _joinNonEmpty([r.s('no'), r.s('title')]),
  subtitleOf: (r) => _joinNonEmpty([r.s('priority'), r.s('assignedTo'), r.s('dueDate').isEmpty ? '' : 'due ${fmtDate(r.s('dueDate'))}', r.s('status')]),
  statusKey: 'status',
  numberPrefix: 'TSK',
  dateKey: 'dueDate',
  descending: true,
  alert: (r) => taskAlert(r),
  beforeSave: taskBefore,
  afterSave: taskAfter,
  actions: [
      RecAction('Start', Icons.play_arrow_rounded, (r) => r.s('status') == 'New' || r.s('status') == 'Assigned' || r.s('status') == 'On Hold', (r) => {'status': 'In Progress'}, ),
      RecAction('Put on hold', Icons.pause_circle_outline, (r) => r.s('status') == 'In Progress', (r) => {'status': 'On Hold'}, ),
      RecAction('Complete', Icons.task_alt, (r) => r.s('status') != 'Completed' && r.s('status') != 'Cancelled' && r.s('status') != 'Waiting for Approval', (r) => r.s('needsApproval') == 'Yes' && r.s('approvalStatus') != 'Approved' ? {'status': 'Waiting for Approval', 'approvalStatus': 'Requested'} : {'status': 'Completed', 'progress': 100}, confirm: 'Mark this task as done?', ),
      RecAction('Approve', Icons.check_circle_outline, (r) => r.s('status') == 'Waiting for Approval', (r) => {'status': 'Completed', 'approvalStatus': 'Approved', 'progress': 100}, roles: {'org_admin', 'manager', 'approver'}, ),
      RecAction('Send back', Icons.undo_rounded, (r) => r.s('status') == 'Waiting for Approval', (r) => {'status': 'In Progress', 'approvalStatus': 'Sent back'}, roles: {'org_admin', 'manager', 'approver'}, confirm: 'Send this task back to the assignee? Add the reason in Edit > Approval note first.', ),
      RecAction('Cancel task', Icons.cancel_outlined, (r) => r.s('status') != 'Completed' && r.s('status') != 'Cancelled', (r) => {'status': 'Cancelled'}, roles: {'org_admin', 'manager'}, confirm: 'Cancel this task?', ),
      RecAction('Reopen', Icons.restart_alt, (r) => r.s('status') == 'Completed' || r.s('status') == 'Cancelled', (r) => {'status': 'In Progress', 'approvalStatus': 'None', 'completedOn': ''}, roles: {'org_admin', 'manager'}, ),
    ],
  children: [ChildDef(tChecklist, 'taskId', 'Sub-tasks / checklist'), ChildDef(tComment, 'taskId', 'Comments'), ChildDef(tTimelog, 'taskId', 'Time log')],
);

final specChecklist = Spec(
  type: tChecklist, title: 'Sub-task', plural: 'Sub-tasks / checklist', icon: Icons.checklist_rounded, color: const Color(0xFF2EA66B),
  fields: [
    Fld('taskId', 'Task', FT.ref, ref: tTask, req: true),
    Fld('item', 'Item', FT.text, req: true),
    Fld('status', 'Status', FT.choice, opts: checkStatuses, def: 'Open'),
  ],
  titleOf: (r) => r.s('item'),
  subtitleOf: (r) => r.s('status'),
  statusKey: 'status',
  alert: (r) => r.s('status') == 'Done' ? 1 : 0,
  beforeSave: mineBefore,
  afterSave: checklistAfter,
  actions: [
      RecAction('Done', Icons.task_alt, (r) => r.s('status') != 'Done', (r) => {'status': 'Done'}, ),
    ],
);

final specComment = Spec(
  type: tComment, title: 'Comment', plural: 'Comments', icon: Icons.forum_rounded, color: const Color(0xFFF0668F),
  fields: [
    Fld('taskId', 'Task', FT.ref, ref: tTask, req: true),
    Fld('message', 'Comment (use @name to mention)', FT.multiline, req: true),
  ],
  titleOf: (r) => r.s('author'),
  subtitleOf: (r) => _joinNonEmpty([fmtDate(r.s('date')), r.s('message')]),
  dateKey: 'date',
  descending: true,
  beforeSave: commentBefore,
);

final specTimelog = Spec(
  type: tTimelog, title: 'Time entry', plural: 'Time log', icon: Icons.timer_rounded, color: const Color(0xFFF08A24),
  fields: [
    Fld('taskId', 'Task', FT.ref, ref: tTask, req: true),
    Fld('date', 'Date', FT.date, req: true),
    Fld('hours', 'Hours', FT.number, req: true),
    Fld('note', 'Note', FT.text),
  ],
  titleOf: (r) => _joinNonEmpty([fmtDate(r.s('date')), '${r.s('hours')} h']),
  subtitleOf: (r) => _joinNonEmpty([r.s('author'), r.s('note')]),
  dateKey: 'date',
  descending: true,
  beforeSave: timeBefore,
  afterSave: timeAfter,
);

final Map<String, Spec> specs = {
  tUnit: specUnit,
  tProject: specProject,
  tTask: specTask,
  tChecklist: specChecklist,
  tComment: specComment,
  tTimelog: specTimelog,
};

/// Choices a person may pick (approvals can only be given by the right roles; the spreadsheet script refuses them from anyone else).
List<String> domainOptions(Spec spec, Fld f, Map<String, dynamic> v) {
  if (spec.type == tTask && f.key == 'approvalStatus' && !Perms.hasAny({'org_admin', 'manager', 'approver'})) return [for (final o in f.opts) if (o != 'Approved') o];
  if (spec.type == tTask && f.key == 'approvalStatus' && !Perms.hasAny({'org_admin', 'manager', 'approver'})) return [for (final o in f.opts) if (o != 'Sent back') o];
  if (spec.type == tTask && f.key == 'status' && !Perms.hasAny({'org_admin', 'manager'})) return [for (final o in f.opts) if (o != 'Cancelled') o];
  return f.opts;
}

/// Called when a field changes in a form (dependent choices).
void domainOnChange(Spec spec, String key, Map<String, dynamic> v) {
}


// ====================================================================== task rules
void _say(String m) {
  final c = navKey.currentContext;
  if (c != null) toast(c, m);
}

/// Light red = overdue, orange = due within 2 days, green = on track; none once completed or cancelled.
int taskAlert(Rec r) {
  final s = r.s('status');
  if (s == 'Completed' || s == 'Cancelled') return 0;
  if (s == 'Waiting for Approval') return 2;
  if (r.s('dueDate').isEmpty) return 1;
  return dateAlert(r.s('dueDate'), 2);
}

Future<Map<String, dynamic>?> taskBefore(Map<String, dynamic> data, Rec? existing) async {
  final app = AppState.instance;
  final mine = existing?.s('createdBy').isNotEmpty == true ? existing!.s('createdBy') : app.mobile;
  data['createdBy'] = mine;
  var who = normMobile('${data['assignedMobile'] ?? ''}');
  if (who.isEmpty) {
    who = app.mobile;
    if ('${data['assignedTo'] ?? ''}'.isEmpty) data['assignedTo'] = app.userName;
  }
  data['assignedMobile'] = who;
  data['mobile'] = who; // the assignee sees the task; the creator keeps access as its author
  final st = '${data['status'] ?? 'New'}';
  final from = parseDate('${data['startDate'] ?? ''}'), to = parseDate('${data['dueDate'] ?? ''}');
  if (from != null && to != null && to.isBefore(from)) {
    _say('The due date is before the start date.');
    return null;
  }
  if (existing == null && '${data['priority']}' == 'Urgent') data['needsApproval'] = 'Yes';
  if (existing == null && st == 'New' && who != app.mobile) data['status'] = 'Assigned';
  final dep = '${data['dependsOn'] ?? ''}';
  if (dep.isNotEmpty && (st == 'In Progress' || st == 'Completed' || st == 'Waiting for Approval')) {
    final d = await Store.get(dep);
    if (d != null && d.s('status') != 'Completed') {
      _say('This task cannot move on until "${d.s('title')}" is completed.');
      return null;
    }
  }
  if (st == 'Completed') {
    if ('${data['needsApproval']}' == 'Yes' && '${data['approvalStatus']}' != 'Approved') {
      data['status'] = 'Waiting for Approval';
      data['approvalStatus'] = 'Requested';
    } else {
      data['progress'] = 100;
      data['completedOn'] = existing?.s('completedOn').isNotEmpty == true ? existing!.s('completedOn') : dateStr(today());
    }
  }
  if (existing != null) {
    for (final k in ['completedOn', 'nextMade', 'statusLog']) {
      if (data[k] == null && existing.s(k).isNotEmpty) data[k] = existing.s(k);
    }
    if (existing.s('status') != '${data['status']}') {
      data['statusLog'] = '${existing.s('statusLog')}${existing.s('statusLog').isEmpty ? '' : '; '}${dateStr(today())} ${existing.s('status')} > ${data['status']} (${app.userName})';
    }
  }
  if ('${data['status']}' == 'Completed' && '${data['completedOn'] ?? ''}'.isEmpty) data['completedOn'] = dateStr(today());
  return data;
}

DateTime _nextDue(DateTime d, String rec) => rec == 'Daily' ? d.add(const Duration(days: 1)) : (rec == 'Weekly' ? d.add(const Duration(days: 7)) : DateTime(d.year, d.month + 1, d.day));

/// A completed repeating task creates the next one (once).
Future<void> taskAfter(Rec r) async {
  if (r.s('status') != 'Completed') return;
  final rec = r.s('recurring');
  if (rec.isEmpty || rec == 'None' || r.s('nextMade') == 'Yes') return;
  final due = parseDate(r.s('dueDate'));
  if (due == null) return;
  await Store.save(tTask, id: r.id, data: {...r.data, 'nextMade': 'Yes'}, audit: false);
  final gap = r.s('startDate').isNotEmpty && parseDate(r.s('startDate')) != null ? due.difference(parseDate(r.s('startDate'))!) : Duration.zero;
  final nd = _nextDue(due, rec);
  final next = {...r.data, 'status': 'Assigned', 'progress': 0, 'approvalStatus': 'None', 'completedOn': '', 'nextMade': '', 'statusLog': '', 'actualHours': '',
    'dueDate': dateStr(nd), if (r.s('startDate').isNotEmpty) 'startDate': dateStr(nd.subtract(gap))};
  next.remove('no');
  await Store.save(tTask, data: next, summary: 'Repeat task: ${r.s('title')}');
}

Future<Map<String, dynamic>?> mineBefore(Map<String, dynamic> data, Rec? existing) async {
  final t = await Store.get('${data['taskId'] ?? ''}');
  data['mobile'] = t?.s('mobile').isNotEmpty == true ? t!.s('mobile') : (existing?.s('mobile').isNotEmpty == true ? existing!.s('mobile') : AppState.instance.mobile);
  return data;
}

Future<Map<String, dynamic>?> commentBefore(Map<String, dynamic> data, Rec? existing) async {
  final app = AppState.instance;
  final t = await Store.get('${data['taskId'] ?? ''}');
  data['author'] = existing?.s('author').isNotEmpty == true ? existing!.s('author') : app.userName;
  data['date'] = existing?.s('date').isNotEmpty == true ? existing!.s('date') : dateStr(today());
  data['mobile'] = t?.s('mobile').isNotEmpty == true ? t!.s('mobile') : app.mobile;
  return data;
}

Future<Map<String, dynamic>?> timeBefore(Map<String, dynamic> data, Rec? existing) async {
  final app = AppState.instance;
  final t = await Store.get('${data['taskId'] ?? ''}');
  data['author'] = existing?.s('author').isNotEmpty == true ? existing!.s('author') : app.userName;
  data['mobile'] = t?.s('mobile').isNotEmpty == true ? t!.s('mobile') : app.mobile;
  if ((double.tryParse('${data['hours'] ?? ''}') ?? 0) <= 0) {
    _say('Enter the hours worked.');
    return null;
  }
  return data;
}

/// Actual hours of a task = sum of its time log.
Future<void> timeAfter(Rec r) async {
  final t = await Store.get(r.s('taskId'));
  if (t == null) return;
  final total = (await Store.list(tTimelog)).where((x) => x.s('taskId') == t.id).fold<double>(0, (a, x) => a + num_(x, 'hours'));
  await Store.save(tTask, id: t.id, data: {...t.data, 'actualHours': double.parse(total.toStringAsFixed(2))}, audit: false);
}

/// Progress follows the checklist when the task has one.
Future<void> checklistAfter(Rec r) async {
  final t = await Store.get(r.s('taskId'));
  if (t == null) return;
  final items = (await Store.list(tChecklist)).where((x) => x.s('taskId') == t.id).toList();
  if (items.isEmpty) return;
  final pct = (items.where((x) => x.s('status') == 'Done').length * 100 / items.length).round();
  if (num_(t, 'progress').round() != pct && t.s('status') != 'Completed') await Store.save(tTask, id: t.id, data: {...t.data, 'progress': pct}, audit: false);
}
