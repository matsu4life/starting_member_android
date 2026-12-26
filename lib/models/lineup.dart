import 'package:uuid/uuid.dart';
import 'player.dart';
import 'match_record.dart';

enum GameFormat {
  five('5人制（フットサル）', 5),
  seven('7人制', 7),
  eight('8人制', 8),
  eleven('11人制', 11),
  custom('その他', 6);

  const GameFormat(this.label, this.defaultPlayerCount);
  final String label;
  final int defaultPlayerCount;
  bool get hasPresets => this != GameFormat.custom;

  /// 試合時間（分）の初期値。試合記録で出場時間を計算するときに使う。
  int get defaultMatchMinutes {
    switch (this) {
      case GameFormat.five:
        return 40;
      case GameFormat.seven:
        return 50;
      case GameFormat.eight:
        return 60;
      case GameFormat.eleven:
        return 90;
      case GameFormat.custom:
        return 60;
    }
  }
}

enum PitchStyle { stripes, checker, diamond, plain }

class FormationSlot {
  final String id;
  final Position position;
  final double xRatio;
  final double yRatio;

  FormationSlot({
    String? id,
    required this.position,
    required this.xRatio,
    required this.yRatio,
  }) : id = id ?? const Uuid().v4();

  Map<String, dynamic> toJson() => {
        'id': id,
        'position': position.name,
        'xRatio': xRatio,
        'yRatio': yRatio,
      };

  factory FormationSlot.fromJson(Map<String, dynamic> json) {
    return FormationSlot(
      id: json['id'] as String?,
      position: Position.values.firstWhere(
        (p) => p.name == json['position'],
        orElse: () => Position.cf,
      ),
      xRatio: (json['xRatio'] as num).toDouble(),
      yRatio: (json['yRatio'] as num).toDouble(),
    );
  }
}

class Formation {
  final String id;
  String name;
  GameFormat gameFormat;
  List<FormationSlot> slots;

  Formation({
    String? id,
    required this.name,
    required this.gameFormat,
    required this.slots,
  }) : id = id ?? const Uuid().v4();

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'gameFormat': gameFormat.name,
        'slots': slots.map((s) => s.toJson()).toList(),
      };

  factory Formation.fromJson(Map<String, dynamic> json) {
    return Formation(
      id: json['id'] as String?,
      name: json['name'] as String,
      gameFormat: GameFormat.values.firstWhere(
        (f) => f.name == json['gameFormat'],
        orElse: () => GameFormat.eleven,
      ),
      slots: (json['slots'] as List<dynamic>)
          .map((s) => FormationSlot.fromJson(s as Map<String, dynamic>))
          .toList(),
    );
  }
}

class PositionAssignment {
  final String id;
  final String slotId;
  final String playerId;

  PositionAssignment({
    String? id,
    required this.slotId,
    required this.playerId,
  }) : id = id ?? const Uuid().v4();

  Map<String, dynamic> toJson() => {
        'id': id,
        'slotId': slotId,
        'playerId': playerId,
      };

  factory PositionAssignment.fromJson(Map<String, dynamic> json) {
    return PositionAssignment(
      id: json['id'] as String?,
      slotId: json['slotId'] as String,
      playerId: json['playerId'] as String,
    );
  }
}

class Lineup {
  final String id;
  DateTime date;
  String opponentName;
  GameFormat gameFormat;
  int customPlayerCount;
  Formation formation;
  List<PositionAssignment> assignments;
  List<String> benchPlayerIds;
  List<String> selectedStaffIds;
  PitchStyle pitchStyle;
  String note;
  MatchRecord? record; // 試合の記録（アーカイブ）。未入力なら null

  Lineup({
    String? id,
    DateTime? date,
    this.opponentName = '',
    this.gameFormat = GameFormat.eleven,
    this.customPlayerCount = 0,
    required this.formation,
    List<PositionAssignment>? assignments,
    List<String>? benchPlayerIds,
    List<String>? selectedStaffIds,
    this.pitchStyle = PitchStyle.stripes,
    this.note = '',
    this.record,
  })  : id = id ?? const Uuid().v4(),
        date = date ?? DateTime.now(),
        assignments = assignments ?? [],
        benchPlayerIds = benchPlayerIds ?? [],
        selectedStaffIds = selectedStaffIds ?? [];

  Map<String, dynamic> toJson() => {
        'id': id,
        'date': date.toIso8601String(),
        'opponentName': opponentName,
        'gameFormat': gameFormat.name,
        'customPlayerCount': customPlayerCount,
        'formation': formation.toJson(),
        'assignments': assignments.map((a) => a.toJson()).toList(),
        'benchPlayerIds': benchPlayerIds,
        'selectedStaffIds': selectedStaffIds,
        'pitchStyle': pitchStyle.name,
        'note': note,
        'record': record?.toJson(),
      };

  factory Lineup.fromJson(Map<String, dynamic> json) {
    return Lineup(
      id: json['id'] as String?,
      date: DateTime.parse(json['date'] as String),
      opponentName: json['opponentName'] as String? ?? '',
      gameFormat: GameFormat.values.firstWhere(
        (f) => f.name == json['gameFormat'],
        orElse: () => GameFormat.eleven,
      ),
      customPlayerCount: json['customPlayerCount'] as int? ?? 0,
      formation: Formation.fromJson(json['formation'] as Map<String, dynamic>),
      assignments: (json['assignments'] as List<dynamic>?)
              ?.map((a) => PositionAssignment.fromJson(a as Map<String, dynamic>))
              .toList() ??
          [],
      benchPlayerIds: List<String>.from(json['benchPlayerIds'] ?? []),
      selectedStaffIds: List<String>.from(json['selectedStaffIds'] ?? []),
      pitchStyle: PitchStyle.values.firstWhere(
        (s) => s.name == json['pitchStyle'],
        orElse: () => PitchStyle.stripes,
      ),
      note: json['note'] as String? ?? '',
      record: json['record'] != null
          ? MatchRecord.fromJson(json['record'] as Map<String, dynamic>)
          : null,
    );
  }
}
