import 'package:flutter/material.dart';
import '../../models/match_record.dart';
import '../../models/player.dart';
import '../../models/team.dart';

const kCardColor = Color(0xFF1E293B);
const kBgColor = Color(0xFF0F172A);
const kAccent = Color(0xFF2563EB);
const kGreen = Color(0xFF16A34A);

String playerLabel(Team team, String? id) {
  if (id == null) return '不明';
  final p = team.players.where((p) => p.id == id).firstOrNull;
  if (p == null) return '（削除済み）';
  return '#${p.number} ${p.name}';
}

String minuteLabel(int m) => m <= 0 ? '--' : "$m'";

/// 黄・赤カードのアイコン
class CardIcon extends StatelessWidget {
  final Color color;
  final double size;
  const CardIcon({super.key, required this.color, this.size = 18});

  @override
  Widget build(BuildContext context) => Container(
        width: size * 0.72,
        height: size,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(2),
        ),
      );
}

Widget eventIcon(MatchEventType t, {double size = 20}) {
  switch (t) {
    case MatchEventType.goal:
      return Icon(Icons.sports_soccer, color: Colors.white, size: size);
    case MatchEventType.opponentGoal:
      return Icon(Icons.sports_soccer, color: Colors.white38, size: size);
    case MatchEventType.ownGoal:
      return Icon(Icons.sports_soccer, color: Colors.orangeAccent, size: size);
    case MatchEventType.yellow:
      return CardIcon(color: const Color(0xFFFACC15), size: size);
    case MatchEventType.red:
      return CardIcon(color: const Color(0xFFDC2626), size: size);
    case MatchEventType.sub:
      return Icon(Icons.swap_horiz, color: Colors.lightBlueAccent, size: size + 2);
  }
}

String eventText(Team team, MatchEvent e) {
  switch (e.type) {
    case MatchEventType.goal:
      final who = e.playerId == null ? (e.note.isEmpty ? '得点' : e.note) : playerLabel(team, e.playerId);
      final ast = e.assistPlayerId != null ? '  （A: ${playerLabel(team, e.assistPlayerId)}）' : '';
      return '$who$ast';
    case MatchEventType.opponentGoal:
      return e.note.isEmpty ? '失点' : '失点  ${e.note}';
    case MatchEventType.ownGoal:
      return 'オウンゴール  ${playerLabel(team, e.playerId)}';
    case MatchEventType.yellow:
      return playerLabel(team, e.playerId);
    case MatchEventType.red:
      return playerLabel(team, e.playerId);
    case MatchEventType.sub:
      return 'OUT ${playerLabel(team, e.playerOutId)}\nIN  ${playerLabel(team, e.playerInId)}';
  }
}

/// タイムラインの1行
class EventTile extends StatelessWidget {
  final Team team;
  final MatchEvent event;
  final VoidCallback? onTap;
  const EventTile({super.key, required this.team, required this.event, this.onTap});

  @override
  Widget build(BuildContext context) {
    final isSub = event.type == MatchEventType.sub;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        child: Row(
          crossAxisAlignment: isSub ? CrossAxisAlignment.start : CrossAxisAlignment.center,
          children: [
            SizedBox(
              width: 40,
              child: Text(
                minuteLabel(event.minute),
                style: const TextStyle(
                  color: Colors.white70,
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
              ),
            ),
            SizedBox(width: 28, child: Center(child: eventIcon(event.type))),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                eventText(team, event),
                style: TextStyle(
                  color: event.type == MatchEventType.opponentGoal
                      ? Colors.white54
                      : Colors.white,
                  fontSize: 15,
                  height: 1.3,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// ピッカーの結果。player==null は「選手なし」（アシストなし/相手OGなど）を選んだ場合。
class PickResult {
  final Player? player;
  const PickResult(this.player);
}

/// 背番号つきの大きなボタンで選手を選ぶ。試合を見ながら片手で押せるサイズにしてある。
/// ×で閉じる/外側タップは null（キャンセル）を返す。
Future<PickResult?> showPlayerPicker(
  BuildContext context, {
  required String title,
  required List<Player> primary,
  List<Player> secondary = const [],
  String? primaryLabel,
  String? secondaryLabel,
  String? noneLabel,
}) {
  return showModalBottomSheet<PickResult>(
    context: context,
    isScrollControlled: true,
    backgroundColor: kCardColor,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (ctx) {
      Widget grid(List<Player> players, {bool dim = false}) => Wrap(
            spacing: 8,
            runSpacing: 8,
            children: players
                .map((p) => _PlayerButton(
                      player: p,
                      dim: dim,
                      onTap: () => Navigator.pop(ctx, PickResult(p)),
                    ))
                .toList(),
          );

      Widget header(String text) => Padding(
            padding: const EdgeInsets.only(top: 16, bottom: 8),
            child: Text(text, style: const TextStyle(color: Colors.white54, fontSize: 12)),
          );

      return DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.7,
        maxChildSize: 0.92,
        minChildSize: 0.4,
        builder: (_, scroll) => ListView(
          controller: scroll,
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(title,
                style: const TextStyle(
                    color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
            if (noneLabel != null) ...[
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: () => Navigator.pop(ctx, const PickResult(null)),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                  side: const BorderSide(color: Colors.white38),
                  foregroundColor: Colors.white,
                ),
                child: Text(noneLabel, style: const TextStyle(fontSize: 16)),
              ),
            ],
            if (primaryLabel != null) header(primaryLabel),
            if (primary.isEmpty)
              const Text('選手がいません', style: TextStyle(color: Colors.white38))
            else
              grid(primary),
            if (secondary.isNotEmpty) ...[
              header(secondaryLabel ?? ''),
              grid(secondary, dim: true),
            ],
          ],
        ),
      );
    },
  );
}

class _PlayerButton extends StatelessWidget {
  final Player player;
  final bool dim;
  final VoidCallback onTap;
  const _PlayerButton({required this.player, required this.dim, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: dim ? const Color(0xFF273449) : kAccent.withValues(alpha: 0.9),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: SizedBox(
          width: 78,
          height: 62,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                '${player.number}',
                style: const TextStyle(
                    color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold, height: 1.1),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Text(
                  player.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white70, fontSize: 11),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 分を-/+で調整する小さなステッパー
class MinuteStepper extends StatelessWidget {
  final int value;
  final ValueChanged<int> onChanged;
  const MinuteStepper({super.key, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton.filledTonal(
          onPressed: value > 0 ? () => onChanged(value - 1) : null,
          icon: const Icon(Icons.remove),
        ),
        SizedBox(
          width: 64,
          child: Text(
            value <= 0 ? '--' : "$value'",
            textAlign: TextAlign.center,
            style: const TextStyle(
                color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
          ),
        ),
        IconButton.filledTonal(
          onPressed: () => onChanged(value + 1),
          icon: const Icon(Icons.add),
        ),
      ],
    );
  }
}
