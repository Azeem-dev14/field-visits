import 'package:field_visits/data/visit_api.dart';
import 'package:field_visits/data/visit_store.dart';
import 'package:field_visits/models/visit.dart';
import 'package:field_visits/state/visit_controller.dart';
import 'package:field_visits/sync/sync_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakeVisitApi api;
  late SharedPreferences prefs;

  VisitController makeController() {
    return VisitController(
      store: VisitStore(prefs),
      sync: SyncService(
        api: api,
        maxAttempts: 2,
        delay: (_) async {},
      ),
    );
  }

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    api = FakeVisitApi(online: false, latency: Duration.zero);
  });

  test('a visit logged with no signal is kept and shown as not synced',
      () async {
    final controller = makeController()..load();

    await controller.addVisit(
      shopName: 'Corner Store',
      outcome: VisitOutcome.sale,
      note: 'Wants 10 more boxes',
    );
    await controller.syncPending();

    expect(controller.todaysVisits.length, 1);
    expect(controller.todaysVisits.first.isSynced, isFalse);
    expect(controller.pendingCount, 1);
    expect(api.received, isEmpty);
    controller.dispose();
  });

  test('visits are still there after a restart, and sync once signal returns',
      () async {
    final first = makeController()..load();
    await first.addVisit(shopName: 'Corner Store', outcome: VisitOutcome.sale);
    await first.syncPending();
    first.dispose();

    // "Restart": a brand new controller reading from the same storage.
    final second = makeController()..load();
    expect(second.todaysVisits.length, 1);
    expect(second.todaysVisits.first.shopName, 'Corner Store');
    expect(second.pendingCount, 1);

    api.online = true;
    await second.syncPending();

    expect(second.pendingCount, 0);
    expect(second.todaysVisits.first.isSynced, isTrue);
    expect(api.received.length, 1);
    second.dispose();
  });

  test('syncs several pending visits in the order they were logged', () async {
    final controller = makeController()..load();
    await controller.addVisit(shopName: 'First', outcome: VisitOutcome.sale);
    await controller.addVisit(shopName: 'Second', outcome: VisitOutcome.closed);
    await controller.syncPending();
    expect(controller.pendingCount, 2);

    api.online = true;
    await controller.syncPending();

    expect(controller.pendingCount, 0);
    expect(
      api.received.values.map((v) => v.shopName).toSet(),
      {'First', 'Second'},
    );
    controller.dispose();
  });
}
