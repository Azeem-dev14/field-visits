import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'data/visit_api.dart';
import 'data/visit_store.dart';
import 'state/visit_controller.dart';
import 'sync/sync_service.dart';
import 'ui/today_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();

  // The "server" is a local stub. Replace FakeVisitApi with a real client
  // and nothing else in the app has to change.
  final api = FakeVisitApi();
  final controller = VisitController(
    store: VisitStore(prefs),
    sync: SyncService(api: api),
  )..load();

  runApp(FieldVisitsApp(controller: controller, api: api));
}

class FieldVisitsApp extends StatelessWidget {
  const FieldVisitsApp({super.key, required this.controller, required this.api});

  final VisitController controller;
  final FakeVisitApi api;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Field Visits',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
        useMaterial3: true,
      ),
      home: TodayScreen(controller: controller, api: api),
    );
  }
}
