import 'package:field_visits/data/visit_api.dart';
import 'package:field_visits/models/visit.dart';
import 'package:field_visits/sync/sync_service.dart';
import 'package:flutter_test/flutter_test.dart';

/// Fails the first [failures] uploads, then succeeds.
class _ScriptedApi implements VisitApi {
  _ScriptedApi({required this.failures});

  int failures;
  int calls = 0;
  final List<Visit> received = [];

  @override
  Future<void> upload(Visit visit) async {
    calls++;
    if (failures > 0) {
      failures--;
      throw const NetworkException('No signal');
    }
    received.add(visit);
  }
}

Visit _visit() => Visit.create(shopName: 'Corner Store', outcome: VisitOutcome.sale);

void main() {
  late List<Duration> waits;

  Future<void> fakeDelay(Duration d) async => waits.add(d);

  setUp(() => waits = []);

  test('marks the visit synced when the first attempt works', () async {
    final api = _ScriptedApi(failures: 0);
    final service = SyncService(api: api, delay: fakeDelay);

    final result = await service.push(_visit());

    expect(result.isSynced, isTrue);
    expect(result.attempts, 1);
    expect(result.lastError, isNull);
    expect(api.calls, 1);
    expect(waits, isEmpty);
  });

  test('retries with doubling waits and then succeeds', () async {
    final api = _ScriptedApi(failures: 2);
    final service = SyncService(api: api, delay: fakeDelay);

    final result = await service.push(_visit());

    expect(result.isSynced, isTrue);
    expect(result.attempts, 3);
    expect(waits, [const Duration(seconds: 1), const Duration(seconds: 2)]);
  });

  test('gives up after maxAttempts and keeps the visit pending', () async {
    final api = _ScriptedApi(failures: 100);
    final service = SyncService(api: api, maxAttempts: 3, delay: fakeDelay);

    final result = await service.push(_visit());

    expect(result.isSynced, isFalse);
    expect(result.attempts, 3);
    expect(result.lastError, 'No signal');
    expect(api.calls, 3);
  });

  test('a later push of the same visit does not create a duplicate', () async {
    final api = FakeVisitApi(latency: Duration.zero);
    final service = SyncService(api: api, delay: fakeDelay);
    final visit = _visit();

    await service.push(visit);
    await service.push(visit); // e.g. the first response was lost

    expect(api.received.length, 1);
  });

  test('a failed push keeps the earlier attempt count', () async {
    final api = FakeVisitApi(online: false, latency: Duration.zero);
    final service = SyncService(api: api, maxAttempts: 2, delay: fakeDelay);

    final first = await service.push(_visit());
    final second = await service.push(first);

    expect(second.attempts, 4);
  });
}
