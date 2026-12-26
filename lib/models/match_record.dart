import 'package:uuid/uuid.dart';

/// 試合イベントの種類
enum MatchEventType {
  goal('得点'),
  opponentGoal('失点'),
  ownGoal('オウンゴール'),
  yellow('警告'),
  red('退場'),
  sub('交代');

  const MatchEventType(this.label);
  final String label;
}

/// 試合の区分（シーズン集計の絞り込みに使う）
enum MatchKind {
  league('リーグ戦'),
  cup('カップ戦'),
  friendly('練習試合');

  const MatchKind(this.label);
  final String label;
}

/// スタッツの種類
enum StatType {
  shots('シュート'),
  shotsOnTarget('枠内シュート'),
  corners('CK'),
  freeKicks('FK'),
  fouls('ファウル'),
  offsides('オフサイド');

  const StatType(this.label);
  final String label;
}

/// 試合中の1イベント。
/// - goal:         playerId=得点者（null=相手OGなど）, assistPlayerId=アシスト
/// - opponentGoal: 選手なし（note に相手の得点者など）
/// - ownGoal:      playerId=オウンゴールした自チーム選手
/// - yellow/red:   playerId=対象選手
/// - sub:          playerOutId → playerInId
class MatchEvent {
  final String id;
  MatchEventType type;
  int minute; // 0 = 分不明
  String? playerId;
  String? assistPlayerId;
  String? playerOutId;
  String? playerInId;
  String note;

  MatchEvent({
    String? id,
    required this.type,
    this.minute = 0,
    this.playerId,
    this.assistPlayerId,
    this.playerOutId,
    this.playerInId,
    this.note = '',
  }) : id = id ?? const Uuid().v4();

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type.name,
        'minute': minute,
        'playerId': playerId,
        'assistPlayerId': assistPlayerId,
        'playerOutId': playerOutId,
        'playerInId': playerInId,
        'note': note,
      };

  factory MatchEvent.fromJson(Map<String, dynamic> json) {
    return MatchEvent(
      id: json['id'] as String?,
      type: MatchEventType.values.firstWhere(
        (t) => t.name == json['type'],
        orElse: () => MatchEventType.goal,
      ),
      minute: json['minute'] as int? ?? 0,
      playerId: json['playerId'] as String?,
      assistPlayerId: json['assistPlayerId'] as String?,
      playerOutId: json['playerOutId'] as String?,
      playerInId: json['playerInId'] as String?,
      note: json['note'] as String? ?? '',
    );
  }
}

/// 試合の記録（Lineup に1対1でぶら下がる）
class MatchRecord {
  List<MatchEvent> events;
  Map<StatType, int> statsFor; // 自チーム
  Map<StatType, int> statsAgainst; // 相手
  MatchKind kind;
  String venue;
  String weather;
  String comment;
  List<String> photoFiles; // match_photos/ 内のファイル名
  int matchMinutes; // 試合時間（出場時間の計算に使用）
  int? scoreForOverride; // イベントを付けず直接スコアを入れた場合
  int? scoreAgainstOverride;

  MatchRecord({
    List<MatchEvent>? events,
    Map<StatType, int>? statsFor,
    Map<StatType, int>? statsAgainst,
    this.kind = MatchKind.league,
    this.venue = '',
    this.weather = '',
    this.comment = '',
    List<String>? photoFiles,
    this.matchMinutes = 90,
    this.scoreForOverride,
    this.scoreAgainstOverride,
  })  : events = events ?? [],
        statsFor = statsFor ?? {},
        statsAgainst = statsAgainst ?? {},
        photoFiles = photoFiles ?? [];

  // ── スコア（イベントから自動計算） ─────────────────────────

  int get derivedFor => events
      .where((e) => e.type == MatchEventType.goal)
      .length;

  int get derivedAgainst => events
      .where((e) =>
          e.type == MatchEventType.opponentGoal ||
          e.type == MatchEventType.ownGoal)
      .length;

  /// 試合結果が入力されているか。コメントや写真だけの記録は「未入力」扱いで、
  /// 勝敗やシーズン集計には含めない。
  bool get isPlayed =>
      events.isNotEmpty ||
      scoreForOverride != null ||
      scoreAgainstOverride != null ||
      hasAnyStat;

  int get scoreFor => scoreForOverride ?? derivedFor;
  int get scoreAgainst => scoreAgainstOverride ?? derivedAgainst;

  /// 勝ち=1 / 引き分け=0 / 負け=-1
  int get result => scoreFor.compareTo(scoreAgainst);

  /// 時間順（同じ分は入力順）に並べたイベント
  List<MatchEvent> get sortedEvents {
    final indexed = events.asMap().entries.toList()
      ..sort((a, b) {
        // 分不明(0)は末尾ではなく入力順に任せる
        final c = a.value.minute.compareTo(b.value.minute);
        return c != 0 ? c : a.key.compareTo(b.key);
      });
    return indexed.map((e) => e.value).toList();
  }

  int stat(StatType t, {required bool mine}) =>
      (mine ? statsFor : statsAgainst)[t] ?? 0;

  void setStat(StatType t, {required bool mine, required int value}) {
    (mine ? statsFor : statsAgainst)[t] = value < 0 ? 0 : value;
  }

  bool get hasAnyStat =>
      statsFor.values.any((v) => v > 0) || statsAgainst.values.any((v) => v > 0);

  Map<String, dynamic> toJson() => {
        'events': events.map((e) => e.toJson()).toList(),
        'statsFor': {for (final e in statsFor.entries) e.key.name: e.value},
        'statsAgainst': {for (final e in statsAgainst.entries) e.key.name: e.value},
        'kind': kind.name,
        'venue': venue,
        'weather': weather,
        'comment': comment,
        'photoFiles': photoFiles,
        'matchMinutes': matchMinutes,
        'scoreForOverride': scoreForOverride,
        'scoreAgainstOverride': scoreAgainstOverride,
      };

  static Map<StatType, int> _statsFromJson(dynamic raw) {
    final out = <StatType, int>{};
    if (raw is Map) {
      for (final t in StatType.values) {
        final v = raw[t.name];
        if (v is int) out[t] = v;
      }
    }
    return out;
  }

  factory MatchRecord.fromJson(Map<String, dynamic> json) {
    return MatchRecord(
      events: (json['events'] as List<dynamic>?)
              ?.map((e) => MatchEvent.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      statsFor: _statsFromJson(json['statsFor']),
      statsAgainst: _statsFromJson(json['statsAgainst']),
      kind: MatchKind.values.firstWhere(
        (k) => k.name == json['kind'],
        orElse: () => MatchKind.league,
      ),
      venue: json['venue'] as String? ?? '',
      weather: json['weather'] as String? ?? '',
      comment: json['comment'] as String? ?? '',
      photoFiles: List<String>.from(json['photoFiles'] ?? []),
      matchMinutes: json['matchMinutes'] as int? ?? 90,
      scoreForOverride: json['scoreForOverride'] as int?,
      scoreAgainstOverride: json['scoreAgainstOverride'] as int?,
    );
  }
}
