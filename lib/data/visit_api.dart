import 'dart:math';

import '../models/visit.dart';

class NetworkException implements Exception {
  const NetworkException(this.message);
  final String message;

  @override
  String toString() => 'NetworkException: $message';
}

/// The server side of the app. Swap this for a real HTTP client later.
abstract class VisitApi {
  /// Uploads one visit. Must be safe to call twice with the same visit.
  /// Throws [NetworkException] when the request fails.
  Future<void> upload(Visit visit);
}

/// A local stand-in for the backend.
///
/// - [online] simulates having or losing signal (the app has a switch for it).
/// - [failureRate] simulates a flaky connection (0.0 to 1.0).
/// - Visits are stored by id, so receiving the same visit twice is harmless,
///   like an idempotency key on a real server.
class FakeVisitApi implements VisitApi {
  FakeVisitApi({
    this.online = true,
    this.latency = const Duration(milliseconds: 600),
    this.failureRate = 0.0,
    Random? random,
  }) : _random = random ?? Random();

  bool online;
  final Duration latency;
  final double failureRate;
  final Random _random;

  /// What the "server" has received, keyed by visit id.
  final Map<String, Visit> received = {};

  @override
  Future<void> upload(Visit visit) async {
    await Future<void>.delayed(latency);
    if (!online) {
      throw const NetworkException('No signal');
    }
    if (_random.nextDouble() < failureRate) {
      throw const NetworkException('Connection dropped');
    }
    received[visit.id] = visit;
  }
}
