import 'package:flutter/material.dart';

import '../data/visit_api.dart';
import '../models/visit.dart';
import '../state/visit_controller.dart';
import 'log_visit_screen.dart';

class TodayScreen extends StatefulWidget {
  const TodayScreen({super.key, required this.controller, required this.api});

  final VisitController controller;
  final FakeVisitApi api;

  @override
  State<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends State<TodayScreen> {
  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    return Scaffold(
      appBar: AppBar(title: const Text("Today's visits")),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => LogVisitScreen(controller: controller),
          ),
        ),
        icon: const Icon(Icons.add),
        label: const Text('Log visit'),
      ),
      body: Column(
        children: [
          // Demo control: lets a reviewer "lose signal" without leaving Wi-Fi.
          SwitchListTile(
            dense: true,
            title: const Text('Simulate no signal'),
            subtitle: const Text('Uploads fail while this is on'),
            value: !widget.api.online,
            onChanged: (off) => setState(() => widget.api.online = !off),
          ),
          ListenableBuilder(
            listenable: controller,
            builder: (context, _) => _SyncBanner(controller: controller),
          ),
          Expanded(
            child: ListenableBuilder(
              listenable: controller,
              builder: (context, _) {
                final visits = controller.todaysVisits;
                if (visits.isEmpty) {
                  return const Center(child: Text('No visits logged today.'));
                }
                return ListView.separated(
                  padding: const EdgeInsets.only(bottom: 88),
                  itemCount: visits.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (_, i) => _VisitTile(visit: visits[i]),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _SyncBanner extends StatelessWidget {
  const _SyncBanner({required this.controller});

  final VisitController controller;

  @override
  Widget build(BuildContext context) {
    final pending = controller.pendingCount;
    if (pending == 0 && !controller.isSyncing) return const SizedBox.shrink();
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.secondaryContainer,
      child: ListTile(
        dense: true,
        leading: controller.isSyncing
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Icon(Icons.cloud_off),
        title: Text(controller.isSyncing
            ? 'Syncing...'
            : '$pending waiting to sync'),
        trailing: TextButton(
          onPressed: controller.isSyncing ? null : controller.syncPending,
          child: const Text('Sync now'),
        ),
      ),
    );
  }
}

class _VisitTile extends StatelessWidget {
  const _VisitTile({required this.visit});

  final Visit visit;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final time = TimeOfDay.fromDateTime(visit.createdAt).format(context);
    final status = visit.isSynced
        ? 'Synced'
        : visit.lastError == null
            ? 'Not synced yet'
            : 'Not synced: ${visit.lastError} (tried ${visit.attempts}x)';

    return ListTile(
      title: Text(visit.shopName),
      subtitle: Text([
        '${visit.outcome.label} · $time',
        if (visit.note.isNotEmpty) visit.note,
        status,
      ].join('\n')),
      isThreeLine: true,
      trailing: Icon(
        visit.isSynced ? Icons.cloud_done : Icons.cloud_upload_outlined,
        color: visit.isSynced ? scheme.primary : scheme.error,
        semanticLabel: visit.isSynced ? 'Synced' : 'Not synced',
      ),
    );
  }
}
