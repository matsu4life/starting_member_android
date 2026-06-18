import 'dart:typed_data';
import 'package:uuid/uuid.dart';

class StaffMember {
  final String id;
  String name;
  String role;
  Uint8List? photoData;
  Uint8List? originalPhotoData;
  String note;

  StaffMember({
    String? id,
    required this.name,
    this.role = '監督',
    this.photoData,
    this.originalPhotoData,
    this.note = '',
  }) : id = id ?? const Uuid().v4();

  String get initial => name.isNotEmpty ? name[0] : '?';

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'role': role,
        'photoData': photoData != null ? List<int>.from(photoData!) : null,
        'originalPhotoData': originalPhotoData != null ? List<int>.from(originalPhotoData!) : null,
        'note': note,
      };

  factory StaffMember.fromJson(Map<String, dynamic> json) {
    return StaffMember(
      id: json['id'] as String?,
      name: json['name'] as String,
      role: json['role'] as String? ?? '監督',
      photoData: json['photoData'] != null
          ? Uint8List.fromList(List<int>.from(json['photoData']))
          : null,
      originalPhotoData: json['originalPhotoData'] != null
          ? Uint8List.fromList(List<int>.from(json['originalPhotoData']))
          : null,
      note: json['note'] as String? ?? '',
    );
  }
}
