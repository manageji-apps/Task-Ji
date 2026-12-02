import 'package:flutter/material.dart';

import '../core/app_state.dart';
import '../core/perms.dart';
import '../core/store.dart';
import '../core/util.dart';
import '../ui.dart';
import 'forms.dart';
import 'notifications_screen.dart';
import 'reports_screen.dart';
import 'users_screen.dart';
import 'backup_screen.dart';
import 'custom_screens.dart';

/// One module of the app (a tile on the phone dashboard, an entry in the Windows sidebar).
class Module {
  final IconData icon;
  final String label;
  final Color color;
  final bool Function() visible;
  final Widget Function() build;
  final bool badge; // pending-approval badge
  const Module(this.icon, this.label, this.color, this.visible, this.build, {this.badge = false});
}

List<Module> allModules() => [
      Module(Icons.task_alt_rounded, 'Tasks', const Color(0xFF2F6AE0), () => Perms.canRead(tTask), () => EntityListScreen(spec: specTask, prefill: {'status': 'New'})),
      Module(Icons.folder_special_rounded, 'Projects', const Color(0xFF8B6CF0), () => Perms.canRead(tProject), () => EntityListScreen(spec: specProject)),
      Module(Icons.timer_rounded, 'Time log', const Color(0xFFF08A24), () => Perms.canRead(tTimelog), () => EntityListScreen(spec: specTimelog, prefill: {'date': dateStr(today())})),
      Module(Icons.checklist_rounded, 'Sub-tasks', const Color(0xFF2EA66B), () => Perms.canRead(tChecklist), () => EntityListScreen(spec: specChecklist)),
      Module(Icons.forum_rounded, 'Comments', const Color(0xFFF0668F), () => Perms.canRead(tComment), () => EntityListScreen(spec: specComment)),
      Module(Icons.person_rounded, 'My tasks', accentGreen, () => true, () => const MyTasksScreen()),
      Module(Icons.view_kanban_rounded, 'Kanban board', accentViolet, () => true, () => const KanbanScreen()),
      Module(Icons.apartment_rounded, 'Teams', const Color(0xFF8B6CF0), () => Perms.canRead(tUnit), () => EntityListScreen(spec: specUnit)),
      Module(Icons.notifications_active_rounded, 'Alerts', accentViolet, () => true, () => const NotificationsScreen()),
      Module(Icons.insights_rounded, 'Reports', accentSky, () => Perms.reports, () => const ReportsScreen()),
      Module(Icons.manage_accounts_rounded, 'Users', accentViolet, () => AppState.instance.isAdmin, () => const UsersScreen()),
      Module(Icons.how_to_reg_rounded, 'Approvals', accentPink, () => AppState.instance.isAdmin, () => const UsersScreen(), badge: true),
      Module(Icons.backup_rounded, 'Backup', accentGreen, () => true, () => const BackupScreen()),
    ];

List<Module> visibleModules() => [for (final m in allModules()) if (m.visible()) m];

/// "+" shortcuts. Only what this person's roles may add.
List<(IconData, String, Color, Widget Function())> quickAddItems() => [
      if (Perms.canWrite(tTask)) (Icons.task_alt_rounded, 'Create a task', const Color(0xFF2F6AE0), () => EntityEditScreen(spec: specTask, prefill: {'status': 'New'})),
      if (Perms.canWrite(tTimelog)) (Icons.timer_rounded, 'Log time', const Color(0xFFF08A24), () => EntityEditScreen(spec: specTimelog, prefill: {'date': dateStr(today())})),
      if (Perms.canWrite(tProject)) (Icons.folder_special_rounded, 'Add a project', const Color(0xFF8B6CF0), () => EntityEditScreen(spec: specProject)),
      (Icons.person_rounded, 'My tasks', const Color(0xFF2EA66B), () => const MyTasksScreen()),
      (Icons.view_kanban_rounded, 'Kanban board', const Color(0xFF8B6CF0), () => const KanbanScreen()),
    ];
