import '../data/visit_api.dart';
import '../models/visit.dart';

typedef DelayFn = Future<void> Function(Duration duration);
typedef NowFn = DateTime Function();

/// Sends one visit to the server, retrying with exponential backoff.
///
/// It never throws for network trouble. It returns the visit either marked as
/// synced, or still pending with the last error recorded, so the caller can
/// save the result and try again later.
class SyncService {
  SyncService({
    required this.api,
    this.maxAttempts = 4,
    this.baseDelay = const Duration(seconds: 1),
    DelayFn? delay,
    NowFn? now,
  })  : _delay = delay ?? ((d) => Future<void>.delayed(d)),
        _now = now ?? DateTime.now;

  final VisitApi api;
  final int maxAttempts;
  final Duration baseDelay;
  final DelayFn _delay;
  final NowFn _now;

  Future<Visit> push(Visit visit) async {
    String? lastError;
    for (var attempt = 0; attempt < maxAttempts; attempt++) {
      if (attempt > 0) {
        // 1s, 2s, 4s, ... between attempts.
        await _delay(baseDelay * (1 << (attempt - 1)));
      }
      try {
        await api.upload(visit);
        return visit.copyWith(
          syncedAt: _now(),
          attempts: visit.attempts + attempt + 1,
          clearError: true,
        );
      } on NetworkException catch (e) {
        lastError = e.message;
      }
    }
    return visit.copyWith(
      attempts: visit.attempts + maxAttempts,
      lastError: lastError,
    );
  }
}
