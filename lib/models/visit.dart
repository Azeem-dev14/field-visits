import 'dart:math';

enum VisitOutcome {
  sale('Sale'),
  followUp('Follow up'),
  noInterest('Not interested'),
  closed('Shop closed');

  const VisitOutcome(this.label);
  final String label;
}

/// One logged shop visit.
///
/// A visit is "synced" once the server has accepted it ([syncedAt] != null).
/// Until then it only exists on the phone and is retried later.
class Visit {
  const Visit({
    required this.id,
    required this.shopName,
    required this.outcome,
    required this.note,
    required this.createdAt,
    this.syncedAt,
    this.attempts = 0,
    this.lastError,
  });

  /// Creates a new, not-yet-synced visit with a locally generated id.
  ///
  /// The id doubles as an idempotency key: if an upload succeeds but the
  /// response is lost, the retry carries the same id and the server can
  /// ignore the duplicate.
  factory Visit.create({
    required String shopName,
    required VisitOutcome outcome,
    String note = '',
    DateTime? now,
  }) {
    final created = now ?? DateTime.now();
    final id =
        '${created.microsecondsSinceEpoch}-${Random().nextInt(0x7fffffff)}';
    return Visit(
      id: id,
      shopName: shopName.trim(),
      outcome: outcome,
      note: note.trim(),
      createdAt: created,
    );
  }

  final String id;
  final String shopName;
  final VisitOutcome outcome;
  final String note;
  final DateTime createdAt;
  final DateTime? syncedAt;

  /// How many upload attempts have been made so far.
  final int attempts;

  /// Message from the most recent failed attempt, if any.
  final String? lastError;

  bool get isSynced => syncedAt != null;

  Visit copyWith({
    DateTime? syncedAt,
    int? attempts,
    String? lastError,
    bool clearError = false,
  }) {
    return Visit(
      id: id,
      shopName: shopName,
      outcome: outcome,
      note: note,
      createdAt: createdAt,
      syncedAt: syncedAt ?? this.syncedAt,
      attempts: attempts ?? this.attempts,
      lastError: clearError ? null : (lastError ?? this.lastError),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'shopName': shopName,
        'outcome': outcome.name,
        'note': note,
        'createdAt': createdAt.toIso8601String(),
        'syncedAt': syncedAt?.toIso8601String(),
        'attempts': attempts,
        'lastError': lastError,
      };

  factory Visit.fromJson(Map<String, dynamic> json) {
    return Visit(
      id: json['id'] as String,
      shopName: json['shopName'] as String,
      outcome: VisitOutcome.values.firstWhere(
        (o) => o.name == json['outcome'],
        orElse: () => VisitOutcome.followUp,
      ),
      note: (json['note'] as String?) ?? '',
      createdAt: DateTime.parse(json['createdAt'] as String),
      syncedAt: json['syncedAt'] == null
          ? null
          : DateTime.parse(json['syncedAt'] as String),
      attempts: (json['attempts'] as int?) ?? 0,
      lastError: json['lastError'] as String?,
    );
  }
}
