import 'package:flutter/material.dart';

import '../core/app_state.dart';
import '../core/db.dart';
import '../core/store.dart';
import '../core/util.dart';
import '../ui.dart';
import '../widgets.dart';
import 'forms.dart';

/// "My tasks" grouped as overdue / today / this week / later, with a one-tap Start / Complete.
class MyTasksScreen extends StatefulWidget {
  const MyTasksScreen({super.key});
  @override
  State<MyTasksScreen> createState() => _MyTasksScreenState();
}

class _MyTasksScreenState extends State<MyTasksScreen> {
  List<Rec> _tasks = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final me = AppState.instance.mobile;
    final t = [for (final x in await Store.list(tTask)) if (x.s('assignedMobile') == me && x.s('status') != 'Completed' && x.s('status') != 'Cancelled') x];
    t.sort((a, b) => (a.s('dueDate').isEmpty ? '9999' : a.s('dueDate')).compareTo(b.s('dueDate').isEmpty ? '9999' : b.s('dueDate')));
    if (mounted) setState(() { _tasks = t; _loading = false; });
  }

  @override
  Widget build(BuildContext context) {
    final groups = <String, List<Rec>>{'Overdue': [], 'Today': [], 'This week': [], 'Later': [], 'No due date': []};
    for (final t in _tasks) {
      if (t.s('dueDate').isEmpty) {
        groups['No due date']!.add(t);
        continue;
      }
      final n = daysTo(t.s('dueDate'));
      groups[n < 0 ? 'Overdue' : (n == 0 ? 'Today' : (n <= 7 ? 'This week' : 'Later'))]!.add(t);
    }
    return SkyScaffold(
      appBar: AppBar(title: const Text('My tasks')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(padding: const EdgeInsets.all(16), children: [
              if (_tasks.isEmpty) const Padding(padding: EdgeInsets.all(24), child: Text('Nothing assigned to you. Well done!', textAlign: TextAlign.center)),
              for (final e in groups.entries)
                if (e.value.isNotEmpty) ...[
                  Padding(padding: const EdgeInsets.fromLTRB(4, 12, 4, 6), child: Text('${e.key} (${e.value.length})', style: serif(18))),
                  for (final t in e.value)
                    RowCard(
                      tint: alertTint(taskAlert(t)),
                      onTap: () async {
                        await Navigator.of(context).push(MaterialPageRoute(builder: (_) => EntityDetailScreen(id: t.id, spec: specTask)));
                        _load();
                      },
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(t.s('title'), style: const TextStyle(fontWeight: FontWeight.w700)),
                          const SizedBox(height: 3),
                          Text([t.s('priority'), if (t.s('dueDate').isNotEmpty) 'due ${fmtDate(t.s('dueDate'))}', t.s('status')].join(' · '), style: TextStyle(color: Theme.of(context).colorScheme.outline, fontSize: 13)),
                        ]),
                      ),
                    ),
                ],
            ]),
    );
  }
}

/// Kanban board: New / In progress / Waiting / Done, scrolled sideways. Tap a card to open it.
class KanbanScreen extends StatefulWidget {
  const KanbanScreen({super.key});
  @override
  State<KanbanScreen> createState() => _KanbanScreenState();
}

class _KanbanScreenState extends State<KanbanScreen> {
  List<Rec> _tasks = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final t = await Store.list(tTask);
    if (mounted) setState(() { _tasks = t; _loading = false; });
  }

  static const _cols = <String, Set<String>>{
    'New': {'New', 'Assigned'},
    'In progress': {'In Progress', 'On Hold'},
    'Waiting': {'Waiting for Approval'},
    'Done': {'Completed'},
  };

  @override
  Widget build(BuildContext context) {
    return SkyScaffold(
      appBar: AppBar(title: const Text('Kanban board')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.all(12), children: [
              for (final c in _cols.entries)
                SizedBox(
                  width: 270,
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Padding(padding: const EdgeInsets.fromLTRB(6, 6, 6, 8), child: Text('${c.key} (${_tasks.where((t) => c.value.contains(t.s('status'))).length})', style: serif(18))),
                    Expanded(
                      child: ListView(children: [
                        for (final t in _tasks.where((t) => c.value.contains(t.s('status'))).take(60))
                          RowCard(
                            tint: alertTint(taskAlert(t)),
                            onTap: () async {
                              await Navigator.of(context).push(MaterialPageRoute(builder: (_) => EntityDetailScreen(id: t.id, spec: specTask)));
                              _load();
                            },
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Text(t.s('title'), maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)),
                                const SizedBox(height: 3),
                                Text([t.s('priority'), t.s('assignedTo')].where((x) => x.isNotEmpty).join(' · '), style: TextStyle(color: Theme.of(context).colorScheme.outline, fontSize: 12)),
                              ]),
                            ),
                          ),
                      ]),
                    ),
                  ]),
                ),
            ]),
    );
  }
}
