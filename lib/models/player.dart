import 'dart:typed_data';
import 'package:uuid/uuid.dart';

enum PlayerStatus { available, absent, injured }

enum Position {
  gk, cb, lb, rb, dmf, cmf, amf, lmf, rmf, lw, rw, cf, ss;

  String get displayName => name.toUpperCase();
}

class Player {
  final String id;
  String name;
  int number;
  Uint8List? photoData;
  Uint8List? originalPhotoData;
  bool backgroundRemoved;
  List<Position> preferredPositions;
  List<String> customPositions;
  bool isCaptain;
  bool isViceCaptain;
  String note;
  PlayerStatus todayStatus;

  Player({
    String? id,
    required this.name,
    required this.number,
    this.photoData,
    this.originalPhotoData,
    this.backgroundRemoved = false,
    List<Position>? preferredPositions,
    List<String>? customPositions,
    this.isCaptain = false,
    this.isViceCaptain = false,
    this.note = '',
    this.todayStatus = PlayerStatus.available,
  })  : id = id ?? const Uuid().v4(),
        preferredPositions = preferredPositions ?? [],
        customPositions = customPositions ?? [];

  String get initial => name.isNotEmpty ? name[0] : '?';

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'number': number,
        'photoData': photoData != null ? List<int>.from(photoData!) : null,
        'originalPhotoData': originalPhotoData != null ? List<int>.from(originalPhotoData!) : null,
        'backgroundRemoved': backgroundRemoved,
        'preferredPositions': preferredPositions.map((p) => p.name).toList(),
        'customPositions': customPositions,
        'isCaptain': isCaptain,
        'isViceCaptain': isViceCaptain,
        'note': note,
        'todayStatus': todayStatus.name,
      };

  factory Player.fromJson(Map<String, dynamic> json) {
    return Player(
      id: json['id'] as String?,
      name: json['name'] as String,
      number: json['number'] as int,
      photoData: json['photoData'] != null
          ? Uint8List.fromList(List<int>.from(json['photoData']))
          : null,
      originalPhotoData: json['originalPhotoData'] != null
          ? Uint8List.fromList(List<int>.from(json['originalPhotoData']))
          : null,
      backgroundRemoved: json['backgroundRemoved'] as bool? ?? false,
      preferredPositions: (json['preferredPositions'] as List<dynamic>?)
              ?.map((e) => Position.values.firstWhere(
                    (p) => p.name == e,
                    orElse: () => Position.cf,
                  ))
              .toList() ??
          [],
      customPositions: List<String>.from(json['customPositions'] ?? []),
      isCaptain: json['isCaptain'] as bool? ?? false,
      isViceCaptain: json['isViceCaptain'] as bool? ?? false,
      note: json['note'] as String? ?? '',
      todayStatus: PlayerStatus.values.firstWhere(
        (s) => s.name == json['todayStatus'],
        orElse: () => PlayerStatus.available,
      ),
    );
  }

  Player copyWith({
    String? name,
    int? number,
    Uint8List? photoData,
    Uint8List? originalPhotoData,
    bool? backgroundRemoved,
    List<Position>? preferredPositions,
    List<String>? customPositions,
    bool? isCaptain,
    bool? isViceCaptain,
    String? note,
    PlayerStatus? todayStatus,
  }) {
    return Player(
      id: id,
      name: name ?? this.name,
      number: number ?? this.number,
      photoData: photoData ?? this.photoData,
      originalPhotoData: originalPhotoData ?? this.originalPhotoData,
      backgroundRemoved: backgroundRemoved ?? this.backgroundRemoved,
      preferredPositions: preferredPositions ?? this.preferredPositions,
      customPositions: customPositions ?? this.customPositions,
      isCaptain: isCaptain ?? this.isCaptain,
      isViceCaptain: isViceCaptain ?? this.isViceCaptain,
      note: note ?? this.note,
      todayStatus: todayStatus ?? this.todayStatus,
    );
  }
}
