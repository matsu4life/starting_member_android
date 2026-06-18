import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../models/lineup.dart';
import '../../models/player.dart';
import '../../models/team.dart';
import '../shared/player_avatar.dart';

class LineupShareCard extends StatelessWidget {
  final Team team;
  final Lineup lineup;
  final List<Player> allPlayers;

  const LineupShareCard({
    super.key,
    required this.team,
    required this.lineup,
    required this.allPlayers,
  });

  @override
  Widget build(BuildContext context) {
    final assignMap = {for (final a in lineup.assignments) a.slotId: a.playerId};
    final dateStr = DateFormat('yyyy/MM/dd').format(lineup.date);

    return Container(
      width: 390,
      height: 700,
      decoration: const BoxDecoration(color: Color(0xFF0F172A)),
      child: Column(
        children: [
          // ヘッダー
          Container(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(team.name,
                        style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 2),
                    Text('vs ${lineup.opponentName.isEmpty ? '---' : lineup.opponentName}',
                        style: const TextStyle(color: Colors.white70, fontSize: 14)),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(dateStr, style: const TextStyle(color: Colors.white70, fontSize: 13)),
                    Text(lineup.formation.name,
                        style: const TextStyle(color: Color(0xFF60A5FA), fontSize: 13)),
                  ],
                ),
              ],
            ),
          ),

          // ピッチ
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: CustomPaint(
                  painter: _SharePitchPainter(style: lineup.pitchStyle),
                  child: LayoutBuilder(
                    builder: (_, constraints) {
                      final w = constraints.maxWidth;
                      final h = constraints.maxHeight;
                      return Stack(
                        children: lineup.formation.slots.map((slot) {
                          final playerId = assignMap[slot.id];
                          final player = playerId != null
                              ? allPlayers.where((p) => p.id == playerId).firstOrNull
                              : null;
                          return Positioned(
                            left: slot.xRatio * w - 22,
                            top: slot.yRatio * h - 30,
                            child: _ShareSlot(slot: slot, player: player),
                          );
                        }).toList(),
                      );
                    },
                  ),
                ),
              ),
            ),
          ),

          // フッター
          Padding(
            padding: const EdgeInsets.all(12),
            child: Text(
              'StartingMember',
              style: TextStyle(color: Colors.white.withOpacity(0.3), fontSize: 11),
            ),
          ),
        ],
      ),
    );
  }
}

class _ShareSlot extends StatelessWidget {
  final FormationSlot slot;
  final Player? player;

  const _ShareSlot({required this.slot, this.player});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (player != null)
          PlayerAvatar(player: player!, size: 36)
        else
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withOpacity(0.1),
              border: Border.all(color: Colors.white38),
            ),
            alignment: Alignment.center,
            child: Text(slot.position.displayName,
                style: const TextStyle(color: Colors.white60, fontSize: 8)),
          ),
        const SizedBox(height: 2),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 1),
          decoration: BoxDecoration(
            color: Colors.black54,
            borderRadius: BorderRadius.circular(3),
          ),
          child: Text(
            player != null ? player!.name.split(' ').last : '',
            style: const TextStyle(color: Colors.white, fontSize: 8),
          ),
        ),
      ],
    );
  }
}

class _SharePitchPainter extends CustomPainter {
  final PitchStyle style;
  _SharePitchPainter({required this.style});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    const c1 = Color(0xFF166534);
    const c2 = Color(0xFF15803D);

    final p1 = Paint()..color = c1;
    final p2 = Paint()..color = c2;

    if (style == PitchStyle.stripes || style == PitchStyle.plain) {
      final stripeW = w / 8;
      for (int i = 0; i < 8; i++) {
        canvas.drawRect(Rect.fromLTWH(i * stripeW, 0, stripeW, h), i.isEven ? p1 : p2);
      }
    } else {
      canvas.drawRect(Rect.fromLTWH(0, 0, w, h), p1);
    }

    final linePaint = Paint()
      ..color = Colors.white.withOpacity(0.5)
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke;

    canvas.drawRect(Rect.fromLTWH(w * 0.05, h * 0.03, w * 0.9, h * 0.94), linePaint);
    canvas.drawLine(Offset(w * 0.05, h * 0.5), Offset(w * 0.95, h * 0.5), linePaint);
    canvas.drawCircle(Offset(w * 0.5, h * 0.5), w * 0.12, linePaint);
    canvas.drawRect(Rect.fromLTWH(w * 0.22, h * 0.03, w * 0.56, h * 0.15), linePaint);
    canvas.drawRect(Rect.fromLTWH(w * 0.22, h * 0.82, w * 0.56, h * 0.15), linePaint);
  }

  @override
  bool shouldRepaint(_SharePitchPainter old) => old.style != style;
}
