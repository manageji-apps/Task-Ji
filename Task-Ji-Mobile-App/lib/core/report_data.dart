import 'db.dart';
import 'store.dart';
import 'util.dart';

class ReportTable {
  final String title;
  final List<String> headers;
  final List<List<String>> rows;
  final List<String> notes;
  ReportTable(this.title, this.headers, this.rows, {this.notes = const []});
}

class DateRange {
  final DateTime from, to; // inclusive
  const DateRange(this.from, this.to);
  bool has(String? s) {
    final d = parseDate(s);
    return d != null && !d.isBefore(from) && !d.isAfter(to);
  }

  String get label => '${fmtDate(dateStr(from))} to ${fmtDate(dateStr(to))}';
}

String _n(num v) => v % 1 == 0 ? '${v.toInt()}' : v.toStringAsFixed(1);
String d(Rec x, String k) => x.s(k).isEmpty ? '' : fmtDate(x.s(k));

/// The reports of the requirements document. Every figure is calculated from the recorded data, not typed in.
const reportNames = ['Tasks', 'Overdue tasks', 'Tasks by status', 'Workload per person', 'Completion rate', 'Time log', 'Waiting for approval'];

Future<ReportTable> buildReport(String name, DateRange r) async {
  switch (name) {
    case 'Tasks':
      final rows = [for (final x in await Store.sorted(tTask)) if (r.has(x.s('dueDate'))) [x.s('no'), x.s('title'), x.s('projectName'), x.s('assignedTo'), x.s('priority'), d(x, 'dueDate'), x.s('status')]];
      return ReportTable(name, ['No', 'Title', 'Project', 'Assigned to', 'Priority', 'Due', 'Status'], rows, notes: []);
    case 'Overdue tasks':
      final rows = [for (final x in await Store.sorted(tTask)) if (r.has(x.s('dueDate')) && (taskAlert(x) == 3)) [x.s('no'), x.s('title'), x.s('assignedTo'), d(x, 'dueDate'), '${-daysTo(x.s('dueDate'))}', x.s('status')]];
      return ReportTable(name, ['No', 'Title', 'Assigned to', 'Due', 'Days late', 'Status'], rows, notes: ['Not completed and past the due date. Tasks more than 7 days late are the ones to escalate to the manager.']);
    case 'Tasks by status':
      final ts = [for (final x in await Store.list(tTask)) if (x.s('dueDate').isEmpty || r.has(x.s('dueDate'))) x];
      final rows = [for (final s in taskStatuses) [s, '${ts.where((x) => x.s('status') == s).length}', ...[for (final p in priorities) '${ts.where((x) => x.s('status') == s && x.s('priority') == p).length}']]];
      return ReportTable(name, ['Status', 'Tasks', ...priorities], rows, notes: [r.label]);
    case 'Workload per person':
      final ts = [for (final x in await Store.list(tTask)) if (x.s('status') != 'Completed' && x.s('status') != 'Cancelled') x];
      final by = <String, List<Rec>>{};
      for (final x in ts) {
        by.putIfAbsent(x.s('assignedTo').isEmpty ? '(unassigned)' : x.s('assignedTo'), () => []).add(x);
      }
      final rows = [for (final e in by.entries) [e.key, '${e.value.length}', '${e.value.where((x) => taskAlert(x) == 3).length}', _n(e.value.fold<double>(0, (a, x) => a + num_(x, 'estHours')))]];
      rows.sort((a, b) => a[0].compareTo(b[0]));
      return ReportTable(name, ['Person', 'Open tasks', 'Overdue', 'Estimated hours'], rows, notes: ['All open tasks']);
    case 'Completion rate':
      final ts = [for (final x in await Store.list(tTask)) if (x.s('dueDate').isEmpty || r.has(x.s('dueDate'))) x];
      final by = <String, List<Rec>>{};
      for (final x in ts) {
        by.putIfAbsent(x.s('assignedTo').isEmpty ? '(unassigned)' : x.s('assignedTo'), () => []).add(x);
      }
      final rows = [for (final e in by.entries) [e.key, '${e.value.length}', '${e.value.where((x) => x.s('status') == 'Completed').length}', '${(e.value.where((x) => x.s('status') == 'Completed').length * 100 / e.value.length).round()}%']];
      rows.sort((a, b) => a[0].compareTo(b[0]));
      return ReportTable(name, ['Person', 'Tasks', 'Completed', 'Completion rate'], rows, notes: [r.label]);
    case 'Time log':
      final rows = [for (final x in await Store.sorted(tTimelog)) if (r.has(x.s('date'))) [d(x, 'date'), x.s('taskName'), x.s('author'), x.s('hours'), x.s('note')]];
      return ReportTable(name, ['Date', 'Task', 'Person', 'Hours', 'Note'], rows, notes: []);
    case 'Waiting for approval':
      final rows = [for (final x in await Store.sorted(tTask)) if (r.has(x.s('dueDate')) && (x.s('status') == 'Waiting for Approval')) [x.s('no'), x.s('title'), x.s('assignedTo'), d(x, 'dueDate')]];
      return ReportTable(name, ['No', 'Title', 'Assigned to', 'Due'], rows, notes: []);
  }
  return ReportTable(name, ['Report'], const [], notes: ['Unknown report']);
}
