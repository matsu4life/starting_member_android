import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../models/lineup.dart';
import '../../models/match_record.dart';
import '../../models/season_stats.dart';
import '../../models/team.dart';
import '../../viewmodels/app_store.dart';
import '../lineup/lineup_setup_view.dart';
import 'event_editor.dart';
import 'match_live_input_view.dart';
import 'match_widgets.dart';

/// 試合1つ分のアーカイブ表示。ここから記録の追加・修正、コメントや写真の追加ができる。
class MatchDetailView extends StatelessWidget {
  final String teamId;
  final String lineupId;
  const MatchDetailView({super.key, required this.teamId, required this.lineupId});

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final team = store.getTeam(teamId);
    final lineup = team?.lineupHistory.where((l) => l.id == lineupId).firstOrNull;
    if (team == null || lineup == null) return const Scaffold(body: SizedBox());

    final r = lineup.record;
    final opponent = lineup.opponentName.isEmpty ? '（対戦相手未設定）' : lineup.opponentName;

    return Scaffold(
      appBar: AppBar(
        title: Text('vs $opponent'),
        actions: [
          IconButton(
            icon: const Icon(Icons.tune),
            tooltip: '試合情報',
            onPressed: () => _editInfo(context, team, lineup),
          ),
          PopupMenuButton<String>(
            onSelected: (v) {
              if (v == 'lineup') {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => LineupSetupView(teamId: teamId, existingLineup: lineup),
                  ),
                );
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'lineup', child: Text('スタメンを編集')),
            ],
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
        children: [
          _Header(team: team, lineup: lineup),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => MatchLiveInputView(teamId: teamId, lineupId: lineupId),
              ),
            ),
            icon: const Icon(Icons.edit_note),
            label: Text(r == null ? '試合を記録する' : '記録を追加・修正する'),
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
          ),
          if (r == null)
            Padding(
              padding: const EdgeInsets.only(top: 24),
              child: Center(
                child: Text(
                  'まだ試合の記録がありません。\n得点・交代・警告などを残せます。',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white.withValues(alpha: 0.4)),
                ),
              ),
            )
          else ...[
            _section('経過'),
            _Timeline(team: team, lineup: lineup, record: r),
            if (r.hasAnyStat) ...[
              _section('スタッツ'),
              _StatsCompare(team: team, lineup: lineup, record: r),
            ],
            _section('出場メンバー'),
            _Participants(team: team, lineup: lineup),
          ],
          _section('コメント'),
          _CommentCard(team: team, lineup: lineup),
          _section('写真'),
          _Photos(team: team, lineup: lineup),
        ],
      ),
    );
  }

  Widget _section(String title) => Padding(
        padding: const EdgeInsets.only(top: 24, bottom: 8),
        child: Text(title,
            style: const TextStyle(
                color: Colors.white70, fontSize: 13, fontWeight: FontWeight.bold)),
      );

  Future<void> _editInfo(BuildContext context, Team team, Lineup lineup) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: kCardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _InfoEditor(teamId: team.id, lineup: lineup),
    );
  }
}

// ── ヘッダー ──────────────────────────────────────────────────

class _Header extends StatelessWidget {
  final Team team;
  final Lineup lineup;
  const _Header({required this.team, required this.lineup});

  @override
  Widget build(BuildContext context) {
    final r = lineup.record;
    const weekdays = ['月', '火', '水', '木', '金', '土', '日'];
    final date =
        '${DateFormat('yyyy/MM/dd').format(lineup.date)} (${weekdays[lineup.date.weekday - 1]})';
    String? badge;
    Color badgeColor = Colors.grey;
    final played = r != null && r.isPlayed;
    if (played) {
      if (r.result > 0) {
        badge = '勝ち';
        badgeColor = kGreen;
      } else if (r.result < 0) {
        badge = '負け';
        badgeColor = const Color(0xFFDC2626);
      } else {
        badge = '引き分け';
        badgeColor = const Color(0xFF64748B);
      }
    }
    final meta = [
      if (r != null) r.kind.label,
      if (r != null && r.venue.isNotEmpty) r.venue,
      if (r != null && r.weather.isNotEmpty) r.weather,
      '${lineup.formation.name}  ${lineup.gameFormat.label}',
    ].join(' ・ ');

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Text(date, style: const TextStyle(color: Colors.white54, fontSize: 13)),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: Text(team.name,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.white, fontSize: 15)),
                ),
                Text(
                  !played ? '- - -' : '${r.scoreFor} - ${r.scoreAgainst}',
                  style: const TextStyle(
                      color: Colors.white, fontSize: 40, fontWeight: FontWeight.bold),
                ),
                Expanded(
                  child: Text(lineup.opponentName.isEmpty ? '相手' : lineup.opponentName,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.white, fontSize: 15)),
                ),
              ],
            ),
            if (badge != null) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
                decoration: BoxDecoration(
                  color: badgeColor,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(badge,
                    style: const TextStyle(
                        color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
              ),
            ],
            const SizedBox(height: 10),
            Text(meta,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white38, fontSize: 12)),
          ],
        ),
      ),
    );
  }
}

// ── 経過 ──────────────────────────────────────────────────────

class _Timeline extends StatelessWidget {
  final Team team;
  final Lineup lineup;
  final MatchRecord record;
  const _Timeline({required this.team, required this.lineup, required this.record});

  @override
  Widget build(BuildContext context) {
    final events = record.sortedEvents;
    if (events.isEmpty) {
      return Text('イベントの記録はありません',
          style: TextStyle(color: Colors.white.withValues(alpha: 0.35)));
    }
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        child: Column(
          children: events
              .map((e) => EventTile(
                    team: team,
                    event: e,
                    onTap: () async {
                      final res = await showEventEditor(context, team: team, event: e);
                      if (res == null || !context.mounted) return;
                      if (res == EventEditResult.deleted) {
                        record.events.removeWhere((x) => x.id == e.id);
                      }
                      await context
                          .read<AppStore>()
                          .saveMatchRecord(team.id, lineup.id, record);
                    },
                  ))
              .toList(),
        ),
      ),
    );
  }
}

// ── スタッツ比較 ──────────────────────────────────────────────

class _StatsCompare extends StatelessWidget {
  final Team team;
  final Lineup lineup;
  final MatchRecord record;
  const _StatsCompare({required this.team, required this.lineup, required this.record});

  @override
  Widget build(BuildContext context) {
    final rows = StatType.values.where((t) =>
        record.stat(t, mine: true) > 0 || record.stat(t, mine: false) > 0);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          children: rows.map((t) {
            final a = record.stat(t, mine: true);
            final b = record.stat(t, mine: false);
            final total = a + b;
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(
                children: [
                  Row(
                    children: [
                      Text('$a',
                          style: const TextStyle(
                              color: Colors.white, fontSize: 17, fontWeight: FontWeight.bold)),
                      Expanded(
                        child: Text(t.label,
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: Colors.white54, fontSize: 12)),
                      ),
                      Text('$b',
                          style: const TextStyle(
                              color: Colors.white, fontSize: 17, fontWeight: FontWeight.bold)),
                    ],
                  ),
                  const SizedBox(height: 4),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(3),
                    child: SizedBox(
                      height: 6,
                      child: Row(
                        children: [
                          Expanded(flex: total == 0 ? 1 : a, child: Container(color: kAccent)),
                          const SizedBox(width: 2),
                          Expanded(
                              flex: total == 0 ? 1 : b,
                              child: Container(color: const Color(0xFF64748B))),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
        ),
      ),
    );
  }
}

// ── 出場メンバー ──────────────────────────────────────────────

class _Participants extends StatelessWidget {
  final Team team;
  final Lineup lineup;
  const _Participants({required this.team, required this.lineup});

  @override
  Widget build(BuildContext context) {
    final lines = playerLinesOf(lineup).values.toList();
    if (lines.isEmpty) {
      return Text('スタメンが未設定です',
          style: TextStyle(color: Colors.white.withValues(alpha: 0.35)));
    }
    final matchMinutes = lineup.record?.matchMinutes ?? lineup.gameFormat.defaultMatchMinutes;
    int numberOf(PlayerMatchLine l) =>
        team.players.where((p) => p.id == l.playerId).firstOrNull?.number ?? 999;
    lines.sort((a, b) {
      if (a.started != b.started) return a.started ? -1 : 1;
      return numberOf(a).compareTo(numberOf(b));
    });

    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        child: Column(
          children: lines.map((l) {
            final marks = <Widget>[];
            if (l.goals > 0) {
              marks.add(_mark(Icons.sports_soccer, Colors.white, l.goals));
            }
            if (l.assists > 0) {
              marks.add(_mark(Icons.assistant, Colors.lightGreenAccent, l.assists));
            }
            if (l.yellows > 0) {
              marks.add(const Padding(
                padding: EdgeInsets.only(left: 6),
                child: CardIcon(color: Color(0xFFFACC15), size: 14),
              ));
            }
            if (l.reds > 0) {
              marks.add(const Padding(
                padding: EdgeInsets.only(left: 6),
                child: CardIcon(color: Color(0xFFDC2626), size: 14),
              ));
            }
            final timing = [
              if (!l.started && l.minuteIn != null) "${l.minuteIn}' IN",
              if (l.minuteOut != null) "${l.minuteOut}' OUT",
            ].join('  ');
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(
                children: [
                  SizedBox(
                    width: 44,
                    child: Text(l.started ? '先発' : '途中',
                        style: TextStyle(
                            color: l.started ? Colors.white54 : Colors.lightBlueAccent,
                            fontSize: 11)),
                  ),
                  Expanded(
                    child: Text(playerLabel(team, l.playerId),
                        style: const TextStyle(color: Colors.white, fontSize: 14)),
                  ),
                  ...marks,
                  SizedBox(
                    width: 96,
                    child: Text(
                      timing.isEmpty ? '${l.minutesPlayed(matchMinutes)}分' : timing,
                      textAlign: TextAlign.right,
                      style: const TextStyle(color: Colors.white38, fontSize: 11),
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _mark(IconData icon, Color color, int n) => Padding(
        padding: const EdgeInsets.only(left: 6),
        child: Row(
          children: [
            Icon(icon, color: color, size: 15),
            if (n > 1) Text('×$n', style: TextStyle(color: color, fontSize: 11)),
          ],
        ),
      );
}

// ── コメント ──────────────────────────────────────────────────

class _CommentCard extends StatelessWidget {
  final Team team;
  final Lineup lineup;
  const _CommentCard({required this.team, required this.lineup});

  @override
  Widget build(BuildContext context) {
    final comment = lineup.record?.comment ?? '';
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => _edit(context, comment),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: SizedBox(
            width: double.infinity,
            child: Text(
              comment.isEmpty ? 'タップして試合の感想や振り返りを書く' : comment,
              style: TextStyle(
                color: comment.isEmpty ? Colors.white38 : Colors.white,
                height: 1.5,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _edit(BuildContext context, String current) async {
    final ctrl = TextEditingController(text: current);
    final text = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('コメント'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          minLines: 4,
          maxLines: 10,
          decoration: const InputDecoration(hintText: '良かった点・課題・次に向けてなど'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('キャンセル')),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
            child: const Text('保存'),
          ),
        ],
      ),
    );
    ctrl.dispose();
    if (text == null || !context.mounted) return;
    final r = lineup.record ??=
        MatchRecord(matchMinutes: lineup.gameFormat.defaultMatchMinutes);
    r.comment = text;
    await context.read<AppStore>().saveMatchRecord(team.id, lineup.id, r);
  }
}

// ── 写真 ──────────────────────────────────────────────────────

class _Photos extends StatelessWidget {
  final Team team;
  final Lineup lineup;
  const _Photos({required this.team, required this.lineup});

  Future<void> _add(BuildContext context) async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: kCardColor,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('ライブラリから選ぶ（複数可）'),
              onTap: () => Navigator.pop(ctx, ImageSource.gallery),
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt),
              title: const Text('カメラで撮る'),
              onTap: () => Navigator.pop(ctx, ImageSource.camera),
            ),
          ],
        ),
      ),
    );
    if (source == null || !context.mounted) return;

    final picker = ImagePicker();
    final store = context.read<AppStore>();
    final List<XFile> files;
    if (source == ImageSource.gallery) {
      files = await picker.pickMultiImage(imageQuality: 80, maxWidth: 1600);
    } else {
      final x = await picker.pickImage(source: source, imageQuality: 80, maxWidth: 1600);
      files = x == null ? [] : [x];
    }
    if (files.isEmpty) return;

    final r = lineup.record ??=
        MatchRecord(matchMinutes: lineup.gameFormat.defaultMatchMinutes);
    for (final f in files) {
      r.photoFiles.add(await store.addMatchPhoto(await f.readAsBytes()));
    }
    await store.saveMatchRecord(team.id, lineup.id, r);
  }

  Future<void> _confirmDelete(BuildContext context, String name) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('写真を削除'),
        content: const Text('この写真を削除しますか？'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('キャンセル')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('削除', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    final store = context.read<AppStore>();
    final r = lineup.record!;
    r.photoFiles.remove(name);
    await store.deleteMatchPhoto(name);
    await store.saveMatchRecord(team.id, lineup.id, r);
  }

  @override
  Widget build(BuildContext context) {
    final store = context.read<AppStore>();
    final names = lineup.record?.photoFiles ?? const <String>[];

    return GridView.count(
      crossAxisCount: 3,
      mainAxisSpacing: 6,
      crossAxisSpacing: 6,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      children: [
        ...names.asMap().entries.map((entry) {
          final file = store.matchPhotoFile(entry.value);
          return GestureDetector(
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => _PhotoViewer(
                  files: names.map((n) => store.matchPhotoFile(n)).toList(),
                  initial: entry.key,
                ),
              ),
            ),
            onLongPress: () => _confirmDelete(context, entry.value),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: file == null
                  ? Container(color: kCardColor)
                  : Image.file(
                      file,
                      fit: BoxFit.cover,
                      cacheWidth: 400,
                      errorBuilder: (_, __, ___) => Container(
                        color: kCardColor,
                        child: const Icon(Icons.broken_image, color: Colors.white24),
                      ),
                    ),
            ),
          );
        }),
        InkWell(
          onTap: () => _add(context),
          borderRadius: BorderRadius.circular(8),
          child: Container(
            decoration: BoxDecoration(
              color: kCardColor,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.white12),
            ),
            child: const Icon(Icons.add_a_photo, color: Colors.white38),
          ),
        ),
      ],
    );
  }
}

class _PhotoViewer extends StatelessWidget {
  final List<File?> files;
  final int initial;
  const _PhotoViewer({required this.files, required this.initial});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(backgroundColor: Colors.black),
      body: PageView.builder(
        controller: PageController(initialPage: initial),
        itemCount: files.length,
        itemBuilder: (_, i) {
          final f = files[i];
          if (f == null) return const SizedBox();
          return InteractiveViewer(child: Center(child: Image.file(f)));
        },
      ),
    );
  }
}

// ── 試合情報の編集 ────────────────────────────────────────────

class _InfoEditor extends StatefulWidget {
  final String teamId;
  final Lineup lineup;
  const _InfoEditor({required this.teamId, required this.lineup});

  @override
  State<_InfoEditor> createState() => _InfoEditorState();
}

class _InfoEditorState extends State<_InfoEditor> {
  late MatchKind _kind;
  late TextEditingController _venue;
  late TextEditingController _weather;
  late int _matchMinutes;
  late bool _manualScore;
  late int _scoreFor;
  late int _scoreAgainst;

  static const _weathers = ['晴れ', '曇り', '雨', '雪', '強風'];

  @override
  void initState() {
    super.initState();
    final r = widget.lineup.record;
    _kind = r?.kind ?? MatchKind.league;
    _venue = TextEditingController(text: r?.venue ?? '');
    _weather = TextEditingController(text: r?.weather ?? '');
    _matchMinutes = r?.matchMinutes ?? widget.lineup.gameFormat.defaultMatchMinutes;
    _manualScore = r?.scoreForOverride != null || r?.scoreAgainstOverride != null;
    _scoreFor = r?.scoreFor ?? 0;
    _scoreAgainst = r?.scoreAgainst ?? 0;
  }

  @override
  void dispose() {
    _venue.dispose();
    _weather.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final lineup = widget.lineup;
    final r = lineup.record ??= MatchRecord(matchMinutes: _matchMinutes);
    r.kind = _kind;
    r.venue = _venue.text.trim();
    r.weather = _weather.text.trim();
    r.matchMinutes = _matchMinutes;
    r.scoreForOverride = _manualScore ? _scoreFor : null;
    r.scoreAgainstOverride = _manualScore ? _scoreAgainst : null;
    await context.read<AppStore>().saveMatchRecord(widget.teamId, lineup.id, r);
    if (mounted) Navigator.pop(context);
  }

  InputDecoration _deco(String label) => InputDecoration(
        labelText: label,
        filled: true,
        fillColor: kBgColor,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide.none,
        ),
      );

  Widget _intStepper(int value, ValueChanged<int> onChanged, {int step = 1, int min = 0}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton.filledTonal(
          onPressed: value - step >= min ? () => onChanged(value - step) : null,
          icon: const Icon(Icons.remove),
        ),
        SizedBox(
          width: 48,
          child: Text('$value',
              textAlign: TextAlign.center,
              style: const TextStyle(
                  color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
        ),
        IconButton.filledTonal(
          onPressed: () => onChanged(value + step),
          icon: const Icon(Icons.add),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
          20, 16, 20, MediaQuery.of(context).viewInsets.bottom + 24),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('試合情報',
                style: TextStyle(
                    color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              children: MatchKind.values
                  .map((k) => ChoiceChip(
                        label: Text(k.label),
                        selected: _kind == k,
                        onSelected: (_) => setState(() => _kind = k),
                      ))
                  .toList(),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _venue,
              style: const TextStyle(color: Colors.white),
              decoration: _deco('会場'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _weather,
              style: const TextStyle(color: Colors.white),
              decoration: _deco('天候'),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              children: _weathers
                  .map((w) => ActionChip(
                        label: Text(w),
                        onPressed: () => setState(() => _weather.text = w),
                      ))
                  .toList(),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                const Expanded(
                  child: Text('試合時間（分）',
                      style: TextStyle(color: Colors.white70)),
                ),
                _intStepper(_matchMinutes, (v) => setState(() => _matchMinutes = v),
                    step: 5, min: 5),
              ],
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('スコアを直接入力する', style: TextStyle(color: Colors.white70)),
              subtitle: const Text('得点を1つずつ記録していない過去の試合向け',
                  style: TextStyle(color: Colors.white38, fontSize: 12)),
              value: _manualScore,
              onChanged: (v) => setState(() => _manualScore = v),
            ),
            if (_manualScore)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _intStepper(_scoreFor, (v) => setState(() => _scoreFor = v)),
                  const Text('-', style: TextStyle(color: Colors.white, fontSize: 20)),
                  _intStepper(_scoreAgainst, (v) => setState(() => _scoreAgainst = v)),
                ],
              ),
            const SizedBox(height: 16),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton(onPressed: _save, child: const Text('保存')),
            ),
          ],
        ),
      ),
    );
  }
}
