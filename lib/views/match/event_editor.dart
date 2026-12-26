import 'package:flutter/material.dart';
import '../../models/match_record.dart';
import '../../models/player.dart';
import '../../models/team.dart';
import 'match_widgets.dart';

enum EventEditResult { saved, deleted }

/// イベントの修正（分・選手・メモ）と削除。変更は「保存」を押したときだけ event に反映される。
Future<EventEditResult?> showEventEditor(
  BuildContext context, {
  required Team team,
  required MatchEvent event,
}) {
  return showModalBottomSheet<EventEditResult>(
    context: context,
    isScrollControlled: true,
    backgroundColor: kCardColor,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (ctx) => _EventEditor(team: team, event: event),
  );
}

class _EventEditor extends StatefulWidget {
  final Team team;
  final MatchEvent event;
  const _EventEditor({required this.team, required this.event});

  @override
  State<_EventEditor> createState() => _EventEditorState();
}

class _EventEditorState extends State<_EventEditor> {
  late int _minute;
  String? _playerId;
  String? _assistId;
  String? _outId;
  String? _inId;
  late TextEditingController _noteCtrl;

  @override
  void initState() {
    super.initState();
    final e = widget.event;
    _minute = e.minute;
    _playerId = e.playerId;
    _assistId = e.assistPlayerId;
    _outId = e.playerOutId;
    _inId = e.playerInId;
    _noteCtrl = TextEditingController(text: e.note);
  }

  @override
  void dispose() {
    _noteCtrl.dispose();
    super.dispose();
  }

  List<Player> get _players =>
      [...widget.team.players]..sort((a, b) => a.number.compareTo(b.number));

  Future<void> _pick({
    required String title,
    required String? current,
    required void Function(String?) assign,
    String? noneLabel,
  }) async {
    final r = await showPlayerPicker(
      context,
      title: title,
      primary: _players,
      noneLabel: noneLabel,
    );
    if (r != null) setState(() => assign(r.player?.id));
  }

  Widget _row(String label, String value, VoidCallback onTap) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(label, style: const TextStyle(color: Colors.white54, fontSize: 13)),
      subtitle: Text(value, style: const TextStyle(color: Colors.white, fontSize: 16)),
      trailing: const Icon(Icons.chevron_right, color: Colors.white38),
      onTap: onTap,
    );
  }

  void _save() {
    final e = widget.event;
    e.minute = _minute;
    e.note = _noteCtrl.text.trim();
    switch (e.type) {
      case MatchEventType.goal:
        e.playerId = _playerId;
        e.assistPlayerId = _assistId;
      case MatchEventType.ownGoal:
      case MatchEventType.yellow:
      case MatchEventType.red:
        e.playerId = _playerId;
      case MatchEventType.sub:
        e.playerOutId = _outId;
        e.playerInId = _inId;
      case MatchEventType.opponentGoal:
        break;
    }
    Navigator.pop(context, EventEditResult.saved);
  }

  @override
  Widget build(BuildContext context) {
    final e = widget.event;
    final team = widget.team;
    return Padding(
      padding: EdgeInsets.fromLTRB(
          20, 16, 20, MediaQuery.of(context).viewInsets.bottom + 24),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                eventIcon(e.type, size: 22),
                const SizedBox(width: 10),
                Text('${e.type.label}を修正',
                    style: const TextStyle(
                        color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
              ],
            ),
            const SizedBox(height: 12),
            Center(child: MinuteStepper(value: _minute, onChanged: (v) => setState(() => _minute = v))),
            const SizedBox(height: 8),
            if (e.type == MatchEventType.goal) ...[
              _row('得点者', _playerId == null ? '不明 / 相手OG' : playerLabel(team, _playerId),
                  () => _pick(
                        title: '得点者',
                        current: _playerId,
                        assign: (v) => _playerId = v,
                        noneLabel: '不明 / 相手のオウンゴール',
                      )),
              _row('アシスト', _assistId == null ? 'なし' : playerLabel(team, _assistId),
                  () => _pick(
                        title: 'アシスト',
                        current: _assistId,
                        assign: (v) => _assistId = v,
                        noneLabel: 'アシストなし',
                      )),
            ],
            if (e.type == MatchEventType.ownGoal ||
                e.type == MatchEventType.yellow ||
                e.type == MatchEventType.red)
              _row('選手', playerLabel(team, _playerId),
                  () => _pick(title: '選手', current: _playerId, assign: (v) => _playerId = v)),
            if (e.type == MatchEventType.sub) ...[
              _row('OUT', playerLabel(team, _outId),
                  () => _pick(title: 'OUT（下がる選手）', current: _outId, assign: (v) => _outId = v)),
              _row('IN', playerLabel(team, _inId),
                  () => _pick(title: 'IN（入る選手）', current: _inId, assign: (v) => _inId = v)),
            ],
            const SizedBox(height: 8),
            TextField(
              controller: _noteCtrl,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                labelText: e.type == MatchEventType.opponentGoal ? 'メモ（相手の得点者など）' : 'メモ（PK・FKなど）',
                filled: true,
                fillColor: kBgColor,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                TextButton.icon(
                  onPressed: () => Navigator.pop(context, EventEditResult.deleted),
                  icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                  label: const Text('削除', style: TextStyle(color: Colors.redAccent)),
                ),
                const Spacer(),
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('キャンセル'),
                ),
                const SizedBox(width: 8),
                FilledButton(onPressed: _save, child: const Text('保存')),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
