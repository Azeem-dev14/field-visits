import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/visit_store.dart';
import '../models/visit.dart';
import '../sync/sync_service.dart';

/// Owns the list of visits. The screens only talk to this class.
///
/// Rule of the app: a visit is written to the phone first, and only then
/// sent to the server. A failed upload can never lose a visit.
class VisitController extends ChangeNotifier {
  VisitController({
    required this.store,
    required this.sync,
    this.retryEvery = const Duration(seconds: 30),
    NowFn? now,
  }) : _now = now ?? DateTime.now;

  final VisitStore store;
  final SyncService sync;
  final Duration retryEvery;
  final NowFn _now;

  List<Visit> _visits = [];
  bool _syncing = false;
  bool _syncAgain = false;
  Future<void>? _running;
  Timer? _timer;

  bool get isSyncing => _syncing;
  int get pendingCount => _visits.where((v) => !v.isSynced).length;

  /// Visits logged today (local time), newest first.
  List<Visit> get todaysVisits {
    final today = _now();
    final list = _visits
        .where((v) =>
            v.createdAt.year == today.year &&
            v.createdAt.month == today.month &&
            v.createdAt.day == today.day)
        .toList();
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  /// Reads saved visits, then tries to sync anything left over from last time.
  void load() {
    _visits = store.loadAll();
    notifyListeners();
    unawaited(syncPending());
    _timer?.cancel();
    _timer = Timer.periodic(retryEvery, (_) {
      if (pendingCount > 0) unawaited(syncPending());
    });
  }

  Future<void> addVisit({
    required String shopName,
    required VisitOutcome outcome,
    String note = '',
  }) async {
    final visit = Visit.create(
      shopName: shopName,
      outcome: outcome,
      note: note,
      now: _now(),
    );
    _visits = [visit, ..._visits];
    await store.saveAll(_visits); // saved on the phone before anything else
    notifyListeners();
    unawaited(syncPending());
  }

  /// Sends every pending visit, oldest first. Safe to call at any time;
  /// if a sync is already running it asks that run to go around once more.
  Future<void> syncPending() {
    final running = _running;
    if (running != null) {
      _syncAgain = true;
      return running; // completes when the extra round has finished too
    }
    return _running = _runSync();
  }

  Future<void> _runSync() async {
    _syncing = true;
    notifyListeners();
    try {
      do {
        _syncAgain = false;
        await _drainQueue();
      } while (_syncAgain);
    } finally {
      _syncing = false;
      _running = null;
      notifyListeners();
    }
  }

  Future<void> _drainQueue() async {
    final queue = _visits.where((v) => !v.isSynced).toList().reversed;
    for (final pending in queue) {
      final result = await sync.push(pending);
      final index = _visits.indexWhere((v) => v.id == pending.id);
      if (index >= 0) {
        _visits = [..._visits]..[index] = result;
        await store.saveAll(_visits);
        notifyListeners();
      }
      // If even the retries failed the network is probably down, so stop and
      // wait for the next trigger instead of hammering it with every visit.
      if (!result.isSynced) return;
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
