import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:screenshot/screenshot.dart';
import 'package:share_plus/share_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:io';
import '../../models/lineup.dart';
import '../../models/player.dart';
import '../../viewmodels/app_store.dart';
import '../shared/player_avatar.dart';
import 'lineup_share_card.dart';

class LineupEditorView extends StatefulWidget {
  final String teamId;
  final Lineup lineup;
  const LineupEditorView({super.key, required this.teamId, required this.lineup});

  @override
  State<LineupEditorView> createState() => _LineupEditorViewState();
}

class _LineupEditorViewState extends State<LineupEditorView> {
  late Lineup _lineup;
  final ScreenshotController _screenshotController = ScreenshotController();
  bool _sharing = false;

  @override
  void initState() {
    super.initState();
    _lineup = widget.lineup;
  }

  Map<String, String> get _assignments {
    return {for (final a in _lineup.assignments) a.slotId: a.playerId};
  }

  void _assign(String slotId, String playerId) {
    setState(() {
      final assignments = List<PositionAssignment>.from(_lineup.assignments);
      assignments.removeWhere((a) => a.slotId == slotId);
      assignments.removeWhere((a) => a.playerId == playerId);
      assignments.add(PositionAssignment(slotId: slotId, playerId: playerId));
      _lineup = Lineup(
        id: _lineup.id,
        date: _lineup.date,
        opponentName: _lineup.opponentName,
        gameFormat: _lineup.gameFormat,
        formation: _lineup.formation,
        assignments: assignments,
        benchPlayerIds: _lineup.benchPlayerIds,
        selectedStaffIds: _lineup.selectedStaffIds,
        pitchStyle: _lineup.pitchStyle,
        note: _lineup.note,
      );
    });
  }

  void _removeFromSlot(String slotId) {
    setState(() {
      final assignments = List<PositionAssignment>.from(_lineup.assignments)
        ..removeWhere((a) => a.slotId == slotId);
      _lineup = Lineup(
        id: _lineup.id,
        date: _lineup.date,
        opponentName: _lineup.opponentName,
        gameFormat: _lineup.gameFormat,
        formation: _lineup.formation,
        assignments: assignments,
        benchPlayerIds: _lineup.benchPlayerIds,
        selectedStaffIds: _lineup.selectedStaffIds,
        pitchStyle: _lineup.pitchStyle,
        note: _lineup.note,
      );
    });
  }

  Future<void> _save() async {
    await context.read<AppStore>().saveLineup(widget.teamId, _lineup);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('スタメンを保存しました')),
      );
    }
  }

  Future<void> _share() async {
    setState(() => _sharing = true);
    try {
      final store = context.read<AppStore>();
      final team = store.getTeam(widget.teamId);
      if (team == null) return;

      final image = await _screenshotController.captureFromLongWidget(
        LineupShareCard(
          team: team,
          lineup: _lineup,
          allPlayers: team.players,
        ),
        pixelRatio: 3.0,
        context: context,
      );

      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/lineup_share.png');
      await file.writeAsBytes(image);

      await Share.shareXFiles(
        [XFile(file.path)],
        text: '${team.name} vs ${_lineup.opponentName}',
      );
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final team = store.getTeam(widget.teamId);
    if (team == null) return const SizedBox();

    final assignMap = _assignments;
    final assignedPlayerIds = assignMap.values.toSet();
    final availablePlayers = team.players
        .where((p) => p.todayStatus == PlayerStatus.available)
        .toList();
    final unassigned = availablePlayers
        .where((p) => !assignedPlayerIds.contains(p.id))
        .toList()
      ..sort((a, b) => a.number.compareTo(b.number));

    return Scaffold(
      appBar: AppBar(
        title: Text(_lineup.opponentName.isEmpty ? 'スタメン編集' : 'vs ${_lineup.opponentName}'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'リセット',
            onPressed: _confirmReset,
          ),
          IconButton(
            icon: const Icon(Icons.save_outlined),
            tooltip: '保存',
            onPressed: _save,
          ),
          IconButton(
            icon: _sharing
                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.share),
            tooltip: 'シェア',
            onPressed: _sharing ? null : _share,
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            flex: 3,
            child: _PitchView(
              lineup: _lineup,
              allPlayers: team.players,
              onSlotTap: (slotId) => _showPlayerPicker(slotId, team.players, assignMap),
              onSlotLongPress: _removeFromSlot,
            ),
          ),
          Container(
            height: 1,
            color: Colors.white12,
          ),
          Expanded(
            flex: 1,
            child: _BenchArea(
              players: unassigned,
              onPlayerTap: (player) => _showSlotPicker(player, assignMap),
            ),
          ),
        ],
      ),
    );
  }

  void _showPlayerPicker(String slotId, List<Player> allPlayers, Map<String, String> assignMap) {
    final assigned = allPlayers
        .where((p) => p.todayStatus == PlayerStatus.available)
        .toList()
      ..sort((a, b) => a.number.compareTo(b.number));

    showModalBottomSheet(
      context: context,
      builder: (_) => Column(
        children: [
          const Padding(
            padding: EdgeInsets.all(12),
            child: Text('選手を選択', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: assigned.length,
              itemBuilder: (_, i) {
                final p = assigned[i];
                final isAssigned = assignMap.values.contains(p.id);
                return ListTile(
                  leading: PlayerAvatar(player: p, size: 36),
                  title: Text(p.name),
                  subtitle: Text('#${p.number}'),
                  trailing: isAssigned ? const Icon(Icons.check, color: Colors.green) : null,
                  onTap: () {
                    Navigator.pop(context);
                    _assign(slotId, p.id);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  void _showSlotPicker(Player player, Map<String, String> assignMap) {
    final slots = _lineup.formation.slots;
    showModalBottomSheet(
      context: context,
      builder: (_) => Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Text('${player.name} を配置するポジション', style: const TextStyle(fontSize: 15)),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: slots.length,
              itemBuilder: (_, i) {
                final slot = slots[i];
                final hasPlayer = assignMap.containsKey(slot.id);
                return ListTile(
                  title: Text(slot.position.displayName),
                  trailing: hasPlayer ? const Icon(Icons.swap_horiz) : null,
                  onTap: () {
                    Navigator.pop(context);
                    _assign(slot.id, player.id);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  void _confirmReset() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('メンバーをリセット'),
        content: const Text('配置をすべてクリアしますか？'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('キャンセル')),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              setState(() {
                _lineup = Lineup(
                  id: _lineup.id,
                  date: _lineup.date,
                  opponentName: _lineup.opponentName,
                  gameFormat: _lineup.gameFormat,
                  formation: _lineup.formation,
                  pitchStyle: _lineup.pitchStyle,
                  note: _lineup.note,
                );
              });
            },
            child: const Text('リセット', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}

class _PitchView extends StatelessWidget {
  final Lineup lineup;
  final List<Player> allPlayers;
  final void Function(String slotId) onSlotTap;
  final void Function(String slotId) onSlotLongPress;

  const _PitchView({
    required this.lineup,
    required this.allPlayers,
    required this.onSlotTap,
    required this.onSlotLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final assignMap = {for (final a in lineup.assignments) a.slotId: a.playerId};

    return LayoutBuilder(
      builder: (_, constraints) {
        final w = constraints.maxWidth;
        final h = constraints.maxHeight;
        return Stack(
          children: [
            // ピッチ背景
            _PitchBackground(style: lineup.pitchStyle, width: w, height: h),
            // スロット
            ...lineup.formation.slots.map((slot) {
              final playerId = assignMap[slot.id];
              final player = playerId != null
                  ? allPlayers.where((p) => p.id == playerId).firstOrNull
                  : null;
              final x = slot.xRatio * w;
              final y = slot.yRatio * h;
              return Positioned(
                left: x - 28,
                top: y - 36,
                child: GestureDetector(
                  onTap: () => onSlotTap(slot.id),
                  onLongPress: () => onSlotLongPress(slot.id),
                  child: _SlotWidget(slot: slot, player: player),
                ),
              );
            }),
          ],
        );
      },
    );
  }
}

class _SlotWidget extends StatelessWidget {
  final FormationSlot slot;
  final Player? player;

  const _SlotWidget({required this.slot, this.player});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (player != null)
          PlayerAvatar(player: player!, size: 44)
        else
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withOpacity(0.15),
              border: Border.all(color: Colors.white.withOpacity(0.4), width: 1.5),
            ),
            alignment: Alignment.center,
            child: Text(
              slot.position.displayName,
              style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
            ),
          ),
        const SizedBox(height: 2),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
          decoration: BoxDecoration(
            color: Colors.black54,
            borderRadius: BorderRadius.circular(4),
          ),
          child: Text(
            player != null ? player!.name.split(' ').last : slot.position.displayName,
            style: const TextStyle(color: Colors.white, fontSize: 9),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

class _PitchBackground extends StatelessWidget {
  final PitchStyle style;
  final double width;
  final double height;

  const _PitchBackground({required this.style, required this.width, required this.height});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(width, height),
      painter: _PitchPainter(style: style),
    );
  }
}

class _PitchPainter extends CustomPainter {
  final PitchStyle style;
  _PitchPainter({required this.style});

  static const _green1 = Color(0xFF166534);
  static const _green2 = Color(0xFF15803D);
  static const _lineColor = Colors.white;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // 芝生の縞模様
    final stripePaint1 = Paint()..color = _green1;
    final stripePaint2 = Paint()..color = _green2;

    switch (style) {
      case PitchStyle.stripes:
        final stripeW = w / 8;
        for (int i = 0; i < 8; i++) {
          canvas.drawRect(
            Rect.fromLTWH(i * stripeW, 0, stripeW, h),
            i.isEven ? stripePaint1 : stripePaint2,
          );
        }
      case PitchStyle.checker:
        final cellW = w / 6;
        final cellH = h / 8;
        for (int row = 0; row < 8; row++) {
          for (int col = 0; col < 6; col++) {
            canvas.drawRect(
              Rect.fromLTWH(col * cellW, row * cellH, cellW, cellH),
              (row + col).isEven ? stripePaint1 : stripePaint2,
            );
          }
        }
      case PitchStyle.diamond:
        canvas.drawRect(Rect.fromLTWH(0, 0, w, h), stripePaint1);
        final path = Path();
        final dw = w / 4;
        final dh = h / 6;
        for (int row = 0; row < 6; row++) {
          for (int col = 0; col < 4; col++) {
            if ((row + col).isEven) {
              final cx = (col + 0.5) * dw;
              final cy = (row + 0.5) * dh;
              path.addPolygon([
                Offset(cx, cy - dh * 0.5),
                Offset(cx + dw * 0.5, cy),
                Offset(cx, cy + dh * 0.5),
                Offset(cx - dw * 0.5, cy),
              ], true);
            }
          }
        }
        canvas.drawPath(path, stripePaint2);
      case PitchStyle.plain:
        canvas.drawRect(Rect.fromLTWH(0, 0, w, h), stripePaint1);
    }

    // ライン描画
    final linePaint = Paint()
      ..color = _lineColor.withOpacity(0.6)
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;

    // 外枠
    canvas.drawRect(Rect.fromLTWH(w * 0.05, h * 0.03, w * 0.9, h * 0.94), linePaint);
    // センターライン
    canvas.drawLine(Offset(w * 0.05, h * 0.5), Offset(w * 0.95, h * 0.5), linePaint);
    // センターサークル
    canvas.drawCircle(Offset(w * 0.5, h * 0.5), w * 0.12, linePaint);
    // ペナルティエリア（上）
    canvas.drawRect(Rect.fromLTWH(w * 0.22, h * 0.03, w * 0.56, h * 0.15), linePaint);
    // ペナルティエリア（下）
    canvas.drawRect(Rect.fromLTWH(w * 0.22, h * 0.82, w * 0.56, h * 0.15), linePaint);
  }

  @override
  bool shouldRepaint(_PitchPainter old) => old.style != style;
}

class _BenchArea extends StatelessWidget {
  final List<Player> players;
  final void Function(Player) onPlayerTap;

  const _BenchArea({required this.players, required this.onPlayerTap});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: Text(
            'ベンチ（${players.length}人）',
            style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 12),
          ),
        ),
        Expanded(
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            itemCount: players.length,
            itemBuilder: (_, i) {
              final p = players[i];
              return GestureDetector(
                onTap: () => onPlayerTap(p),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      PlayerAvatar(player: p, size: 40),
                      const SizedBox(height: 2),
                      Text(
                        p.name.split(' ').last,
                        style: const TextStyle(color: Colors.white70, fontSize: 9),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
