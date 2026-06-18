import 'package:flutter/material.dart';
import '../../models/player.dart';

class PlayerAvatar extends StatelessWidget {
  final Player player;
  final double size;

  const PlayerAvatar({super.key, required this.player, this.size = 44});

  @override
  Widget build(BuildContext context) {
    if (player.photoData != null) {
      return ClipOval(
        child: Image.memory(
          player.photoData!,
          width: size,
          height: size,
          fit: BoxFit.cover,
        ),
      );
    }
    return Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        color: Color(0xFF2563EB),
      ),
      alignment: Alignment.center,
      child: Text(
        '${player.number}',
        style: TextStyle(
          color: Colors.white,
          fontSize: size * 0.38,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}

class StaffAvatar extends StatelessWidget {
  final dynamic staff;
  final double size;

  const StaffAvatar({super.key, required this.staff, this.size = 44});

  @override
  Widget build(BuildContext context) {
    if (staff.photoData != null) {
      return ClipOval(
        child: Image.memory(
          staff.photoData!,
          width: size,
          height: size,
          fit: BoxFit.cover,
        ),
      );
    }
    return Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        color: Color(0xFF64748B),
      ),
      alignment: Alignment.center,
      child: Text(
        staff.initial ?? '?',
        style: TextStyle(
          color: Colors.white,
          fontSize: size * 0.4,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}
