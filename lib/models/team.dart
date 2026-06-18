import 'dart:typed_data';
import 'package:uuid/uuid.dart';
import 'player.dart';
import 'staff.dart';
import 'lineup.dart';

enum JerseyPattern { solid, stripes, halves, quarters, diagonal }

class Team {
  final String id;
  String name;
  Uint8List? emblemData;
  String? flagEmoji;
  JerseyPattern jerseyPattern;
  String jerseyPrimaryHex;
  String jerseySecondaryHex;
  String jerseyPantsHex;
  String jerseySockHex;
  List<Player> players;
  List<StaffMember> staff;
  List<Lineup> lineupHistory;
  DateTime createdAt;

  Team({
    String? id,
    required this.name,
    this.emblemData,
    this.flagEmoji,
    this.jerseyPattern = JerseyPattern.solid,
    this.jerseyPrimaryHex = '2563EB',
    this.jerseySecondaryHex = 'FFFFFF',
    this.jerseyPantsHex = '1D4ED8',
    this.jerseySockHex = 'FFFFFF',
    List<Player>? players,
    List<StaffMember>? staff,
    List<Lineup>? lineupHistory,
    DateTime? createdAt,
  })  : id = id ?? const Uuid().v4(),
        players = players ?? [],
        staff = staff ?? [],
        lineupHistory = lineupHistory ?? [],
        createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'emblemData': emblemData != null ? List<int>.from(emblemData!) : null,
        'flagEmoji': flagEmoji,
        'jerseyPattern': jerseyPattern.name,
        'jerseyPrimaryHex': jerseyPrimaryHex,
        'jerseySecondaryHex': jerseySecondaryHex,
        'jerseyPantsHex': jerseyPantsHex,
        'jerseySockHex': jerseySockHex,
        'players': players.map((p) => p.toJson()).toList(),
        'staff': staff.map((s) => s.toJson()).toList(),
        'lineupHistory': lineupHistory.map((l) => l.toJson()).toList(),
        'createdAt': createdAt.toIso8601String(),
      };

  factory Team.fromJson(Map<String, dynamic> json) {
    return Team(
      id: json['id'] as String?,
      name: json['name'] as String,
      emblemData: json['emblemData'] != null
          ? Uint8List.fromList(List<int>.from(json['emblemData']))
          : null,
      flagEmoji: json['flagEmoji'] as String?,
      jerseyPattern: JerseyPattern.values.firstWhere(
        (p) => p.name == json['jerseyPattern'],
        orElse: () => JerseyPattern.solid,
      ),
      jerseyPrimaryHex: json['jerseyPrimaryHex'] as String? ?? '2563EB',
      jerseySecondaryHex: json['jerseySecondaryHex'] as String? ?? 'FFFFFF',
      jerseyPantsHex: json['jerseyPantsHex'] as String? ?? '1D4ED8',
      jerseySockHex: json['jerseySockHex'] as String? ?? 'FFFFFF',
      players: (json['players'] as List<dynamic>?)
              ?.map((p) => Player.fromJson(p as Map<String, dynamic>))
              .toList() ??
          [],
      staff: (json['staff'] as List<dynamic>?)
              ?.map((s) => StaffMember.fromJson(s as Map<String, dynamic>))
              .toList() ??
          [],
      lineupHistory: (json['lineupHistory'] as List<dynamic>?)
              ?.map((l) => Lineup.fromJson(l as Map<String, dynamic>))
              .toList() ??
          [],
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'] as String)
          : DateTime.now(),
    );
  }
}
