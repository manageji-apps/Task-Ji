import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:task_ji/core/app_state.dart';
import 'package:task_ji/core/db.dart';
import 'package:task_ji/core/report_data.dart';
import 'package:task_ji/core/store.dart';
import 'package:task_ji/core/util.dart';
import 'package:task_ji/screens/dashboard.dart';
import 'package:task_ji/screens/forms.dart';
import 'package:task_ji/screens/notifications_screen.dart';
import 'package:task_ji/screens/reports_screen.dart';
import 'package:task_ji/ui.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

final ids = <String, String>{};
final samples = <String, Map<String, dynamic>>{
    tProject: {"name": "Website revamp", "description": "New site for the campaign", "status": "Active"},
    tTask: {"title": "Draft the newsletter", "priority": "High", "assignedTo": "Ravi", "dueDate": "2030-01-10", "status": "In Progress", "progress": 30},
    tChecklist: {"item": "Collect photos", "status": "Open"},
    tComment: {"message": "Draft is ready for review @Asha", "author": "Ravi", "date": "2026-11-25"},
    tTimelog: {"date": "2026-11-25", "hours": 2.5, "note": "Outline", "author": "Ravi"},
};

Future<void> show(WidgetTester t, Widget w, {Size size = const Size(420, 900)}) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  await t.runAsync(() async {
    await t.pumpWidget(MaterialApp(theme: buildTheme(Brightness.light), builder: (c, child) => SkyBackground(child: child!), home: KeyedSubtree(key: UniqueKey(), child: w)));
    for (var i = 0; i < 3; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 300));
      await t.pump(const Duration(milliseconds: 100));
    }
  });
  await t.pump(const Duration(milliseconds: 300));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    final dir = await Directory.systemTemp.createTemp('ji_test');
    await databaseFactory.setDatabasesPath(dir.path);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(const MethodChannel('plugins.flutter.io/path_provider'), (call) async => dir.path);
    final a = AppState.instance;
    a.session = {'mobile': '9000000001', 'name': 'Admin One', 'role': 'admin', 'status': 'approved', 'orgId': 'org1', 'local': true};
    a.org = {'id': 'org1', 'name': 'Grace Org', 'code': 'ABCDEFGH'};
    final u = await Store.save(tUnit, data: {'name': 'Main branch'});
    ids[tUnit] = u.id;
    for (final e in samples.entries) {
      final d = {...e.value};
      if (specs[e.key]!.field('unitId') != null) d['unitId'] = u.id;
      ids[e.key] = (await Store.save(e.key, data: d)).id;
    }
  });

  testWidgets('dashboard on a phone and on a wide window', (t) async {
    await show(t, Scaffold(body: DashboardBody(open: (_) {})));
    expect(find.text('At a Glance'), findsOneWidget);
    await show(t, Scaffold(body: DashboardBody(open: (_) {}, showTools: false)), size: const Size(1280, 800));
    expect(find.text('At a Glance'), findsOneWidget);
  });

  testWidgets('every list, detail and form renders', (t) async {
    for (final spec in specs.values) {
      await show(t, EntityListScreen(spec: spec));
      expect(find.byType(RecordRow), findsWidgets, reason: spec.plural);
      await show(t, EntityDetailScreen(id: ids[spec.type]!, spec: spec));
      expect(find.text(spec.title), findsWidgets, reason: spec.title);
      await show(t, EntityEditScreen(spec: spec, id: ids[spec.type]));
      expect(find.byType(TextFormField), findsWidgets, reason: spec.title);
    }
  });

  testWidgets('alerts and reports', (t) async {
    await show(t, const NotificationsScreen());
    await show(t, const ReportsScreen());
    for (final n in reportNames) {
      final r = await t.runAsync(() => buildReport(n, DateRange(DateTime(2000), DateTime(2100))));
      expect(r!.headers, isNotEmpty, reason: n);
    }
  });

  test('task: dependency, approval, repeat and time log', () async {
    Rec t(Map<String, dynamic> m) => Rec(id: 't', orgId: '', type: tTask, data: m, updatedAt: '');
    expect(taskAlert(t({'status': 'In Progress', 'dueDate': '2000-01-01'})), 3);
    expect(taskAlert(t({'status': 'In Progress', 'dueDate': dateStr(today().add(const Duration(days: 1)))})), 2);
    expect(taskAlert(t({'status': 'In Progress', 'dueDate': dateStr(today().add(const Duration(days: 20)))})), 1);
    expect(taskAlert(t({'status': 'Completed', 'dueDate': '2000-01-01'})), 0);
    final a = await Store.save(tTask, data: {'title': 'A', 'status': 'In Progress', 'dueDate': '2030-01-10'});
    expect(await taskBefore({'title': 'B', 'status': 'In Progress', 'dependsOn': a.id, 'priority': 'Low'}, null), isNull);
    final ok = await taskBefore({'title': 'C', 'status': 'In Progress', 'priority': 'Low'}, null);
    expect(ok, isNotNull);
    final urgent = await taskBefore({'title': 'D', 'status': 'New', 'priority': 'Urgent'}, null);
    expect(urgent!['needsApproval'], 'Yes');
    final done = await taskBefore({'title': 'D', 'status': 'Completed', 'needsApproval': 'Yes', 'approvalStatus': 'None', 'priority': 'High'}, null);
    expect(done!['status'], 'Waiting for Approval');
    final done2 = await taskBefore({'title': 'D', 'status': 'Completed', 'needsApproval': 'Yes', 'approvalStatus': 'Approved', 'priority': 'High'}, null);
    expect(done2!['status'], 'Completed');
    expect(done2['progress'], 100);
    final rep = await Store.save(tTask, data: {'title': 'Weekly report', 'status': 'Completed', 'recurring': 'Weekly', 'dueDate': '2030-02-04', 'assignedMobile': '9000000001'});
    final reps = (await Store.list(tTask)).where((x) => x.s('title') == 'Weekly report').toList();
    expect(reps.length, 2);
    expect(reps.where((x) => x.s('dueDate') == '2030-02-11' && x.s('status') == 'Assigned').length, 1);
    expect(rep.s('recurring'), 'Weekly');
    await Store.save(tTimelog, data: {'taskId': a.id, 'date': '2030-01-05', 'hours': 2});
    await Store.save(tTimelog, data: {'taskId': a.id, 'date': '2030-01-06', 'hours': 1.5});
    expect(num_((await Store.get(a.id))!, 'actualHours'), 3.5);
  });
}
