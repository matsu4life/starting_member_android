import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/lineup.dart';
import '../../models/match_record.dart';
import '../../models/player.dart';
import '../../models/season_stats.dart';
import '../../models/team.dart';
import '../../viewmodels/app_store.dart';
import 'event_editor.dart';
import 'match_widgets.dart';

/// 試合を見ながら記録するための入力画面。
/// 大きなボタン＋数タップで入力でき、変更はそのつど自動保存される。
class MatchLiveInputView extends StatefulWidget {
  final String teamId;
  final String lineupId;
  const MatchLiveInputView({super.key, required this.teamId, required this.lineupId});

  @override
  State<MatchLiveInputView> createState() => _MatchLiveInputViewState();
}

class _MatchLiveInputViewState extends State<MatchLiveInputView> {
  // 試合時計。使わなくても記録は付けられる（その場合は直前のイベントの分を引き継ぐ）
  final Stopwatch _sw = Stopwatch();
  Timer? _ticker;
  int _offsetSec = 0;
  bool _clockUsed = false;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(milliseconds: 500), (_) {
      if (_sw.isRunning && mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  int get _elapsedSec => _offsetSec + _sw.elapsed.inSeconds;

  Lineup? _lineupOf(Team team) =>
      team.lineupHistory.where((l) => l.id == widget.lineupId).firstOrNull;

  int _currentMinute(MatchRecord? r) {
    if (_clockUsed) return _elapsedSec ~/ 60 + 1;
    if (r == null || r.events.isEmpty) return 0;
    return r.events.last.minute;
  }

  Future<void> _mutate(Team team, Lineup lineup, void Function(MatchRecord r) fn) async {
    final r = lineup.record ??=
        MatchRecord(matchMinutes: lineup.gameFormat.defaultMatchMinutes);
    fn(r);
    await context.read<AppStore>().saveMatchRecord(team.id, lineup.id, r);
  }

  Future<void> _addEvent(Team team, Lineup lineup, MatchEvent e) async {
    // 画面・スコアは即時に更新されるので、保存完了を待たずに「取り消す」を出す
    final saving = _mutate(team, lineup, (r) => r.events.add(e));
    if (mounted) {
      // 前のスナックバーは即座に消す（退場アニメ中に古い「取り消す」を押して
      // 直前ではないイベントを消してしまうのを防ぐ）
      ScaffoldMessenger.of(context)
        ..removeCurrentSnackBar()
        ..showSnackBar(SnackBar(
          duration: const Duration(seconds: 4),
          content: Text('${minuteLabel(e.minute)}  ${e.type.label}を記録しました'),
          action: SnackBarAction(
            label: '取り消す',
            onPressed: () =>
                _mutate(team, lineup, (r) => r.events.removeWhere((x) => x.id == e.id)),
          ),
        ));
    }
    await saving;
  }

  // ── 選手リスト ────────────────────────────────────────────

  List<Player> _sorted(Iterable<Player> ps) =>
      ps.toList()..sort((a, b) => a.number.compareTo(b.number));

  /// ピッチ上の選手。先発が未登録の試合は全選手を候補にする。
  List<Player> _onField(Team team, Lineup lineup) {
    final ids = onFieldNow(lineup, lineup.record?.events ?? const []);
    if (ids.isEmpty) return _sorted(team.players);
    return _sorted(team.players.where((p) => ids.contains(p.id)));
  }

  List<Player> _offField(Team team, Lineup lineup) {
    final ids = onFieldNow(lineup, lineup.record?.events ?? const []);
    if (ids.isEmpty) return const [];
    return _sorted(team.players.where((p) => !ids.contains(p.id)));
  }

  // ── 各ボタンの動作 ────────────────────────────────────────

  Future<void> _goal(Team team, Lineup lineup) async {
    final scorer = await showPlayerPicker(
      context,
      title: '得点したのは？',
      primary: _onField(team, lineup),
      primaryLabel: 'ピッチ上',
      secondary: _offField(team, lineup),
      secondaryLabel: 'ベンチ・その他',
      noneLabel: '不明 / 相手のオウンゴール',
    );
    if (scorer == null || !mounted) return;

    final others = _onField(team, lineup).where((p) => p.id != scorer.player?.id).toList();
    // アシストを選ばずに閉じても得点は残す（あとから直せる）
    final assist = await showPlayerPicker(
      context,
      title: 'アシストは？',
      primary: others,
      primaryLabel: 'ピッチ上',
      secondary: _offField(team, lineup),
      secondaryLabel: 'ベンチ・その他',
      noneLabel: 'アシストなし',
    );
    if (!mounted) return;

    await _addEvent(
      team,
      lineup,
      MatchEvent(
        type: MatchEventType.goal,
        minute: _currentMinute(lineup.record),
        playerId: scorer.player?.id,
        assistPlayerId: assist?.player?.id,
      ),
    );
  }

  Future<void> _opponentGoal(Team team, Lineup lineup) => _addEvent(
        team,
        lineup,
        MatchEvent(type: MatchEventType.opponentGoal, minute: _currentMinute(lineup.record)),
      );

  Future<void> _singlePlayerEvent(
      Team team, Lineup lineup, MatchEventType type, String title) async {
    final r = await showPlayerPicker(
      context,
      title: title,
      primary: _onField(team, lineup),
      primaryLabel: 'ピッチ上',
      secondary: _offField(team, lineup),
      secondaryLabel: 'ベンチ・その他',
    );
    if (r?.player == null || !mounted) return;
    await _addEvent(
      team,
      lineup,
      MatchEvent(type: type, minute: _currentMinute(lineup.record), playerId: r!.player!.id),
    );
  }

  Future<void> _substitution(Team team, Lineup lineup) async {
    final out = await showPlayerPicker(
      context,
      title: 'OUT（下がる選手）',
      primary: _onField(team, lineup),
    );
    if (out?.player == null || !mounted) return;

    final offField = _offField(team, lineup);
    final bench = offField.where((p) => lineup.benchPlayerIds.contains(p.id)).toList();
    final rest = offField.where((p) => !lineup.benchPlayerIds.contains(p.id)).toList();

    final inn = await showPlayerPicker(
      context,
      title: 'IN（入る選手）',
      primary: bench.isNotEmpty ? bench : rest,
      primaryLabel: bench.isNotEmpty ? 'ベンチ' : 'ベンチ外',
      secondary: bench.isNotEmpty ? rest : const [],
      secondaryLabel: 'その他',
    );
    if (inn?.player == null || !mounted) return;

    await _addEvent(
      team,
      lineup,
      MatchEvent(
        type: MatchEventType.sub,
        minute: _currentMinute(lineup.record),
        playerOutId: out!.player!.id,
        playerInId: inn!.player!.id,
      ),
    );
  }

  Future<void> _editEvent(Team team, Lineup lineup, MatchEvent e) async {
    final result = await showEventEditor(context, team: team, event: e);
    if (result == null || !mounted) return;
    await _mutate(team, lineup, (r) {
      if (result == EventEditResult.deleted) r.events.removeWhere((x) => x.id == e.id);
    });
  }

  // ── 時計 ──────────────────────────────────────────────────

  void _toggleClock() {
    setState(() {
      _clockUsed = true;
      if (_sw.isRunning) {
        _sw.stop();
      } else {
        _sw.start();
      }
    });
  }

  void _secondHalf(int matchMinutes) {
    setState(() {
      _clockUsed = true;
      _offsetSec = (matchMinutes ~/ 2) * 60;
      _sw
        ..reset()
        ..start();
    });
  }

  Future<void> _setClock() async {
    final ctrl = TextEditingController(text: '${_elapsedSec ~/ 60}');
    final minutes = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('時計を合わせる'),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.number,
          autofocus: true,
          decoration: const InputDecoration(suffixText: '分'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('キャンセル')),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, int.tryParse(ctrl.text.trim())),
            child: const Text('OK'),
          ),
        ],
      ),
    );
    ctrl.dispose();
    if (minutes == null) return;
    setState(() {
      _clockUsed = true;
      _offsetSec = minutes * 60;
      _sw.reset();
    });
  }

  // ── 画面 ──────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final team = context.watch<AppStore>().getTeam(widget.teamId);
    final lineup = team == null ? null : _lineupOf(team);
    if (team == null || lineup == null) return const Scaffold(body: SizedBox());
    final r = lineup.record;

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(lineup.opponentName.isEmpty ? '試合を記録' : 'vs ${lineup.opponentName}'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('完了'),
            ),
          ],
        ),
        body: Column(
          children: [
            _ScoreHeader(team: team, lineup: lineup),
            const TabBar(tabs: [Tab(text: '記録'), Tab(text: 'スタッツ')]),
            Expanded(
              child: TabBarView(
                children: [
                  _recordTab(team, lineup, r),
                  _StatsTab(
                    record: r,
                    teamName: team.name,
                    opponentName: lineup.opponentName,
                    onChange: (t, mine, delta) => _mutate(
                      team,
                      lineup,
                      (rec) => rec.setStat(t,
                          mine: mine, value: rec.stat(t, mine: mine) + delta),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _recordTab(Team team, Lineup lineup, MatchRecord? r) {
    final events = (r?.sortedEvents ?? const <MatchEvent>[]).reversed.toList();
    final matchMinutes = r?.matchMinutes ?? lineup.gameFormat.defaultMatchMinutes;
    final mm = (_elapsedSec ~/ 60).toString().padLeft(2, '0');
    final ss = (_elapsedSec % 60).toString().padLeft(2, '0');

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      children: [
        // 時計
        Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: InkWell(
                          onTap: _setClock,
                          borderRadius: BorderRadius.circular(8),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                '$mm:$ss',
                                style: TextStyle(
                                  color: _sw.isRunning ? Colors.white : Colors.white54,
                                  fontSize: 34,
                                  fontWeight: FontWeight.bold,
                                  fontFeatures: const [FontFeature.tabularFigures()],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    FilledButton.icon(
                      onPressed: _toggleClock,
                      icon: Icon(_sw.isRunning ? Icons.pause : Icons.play_arrow),
                      label: Text(_sw.isRunning ? '停止' : (_clockUsed ? '再開' : '開始')),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton(
                      onPressed: () => _secondHalf(matchMinutes),
                      child: const Text('後半'),
                    ),
                  ],
                ),
                if (!_clockUsed)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      '時計を使うと「何分」が自動で入ります。使わなくても記録できます。',
                      style: TextStyle(color: Colors.white.withValues(alpha: 0.4), fontSize: 11),
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        // 得点 / 失点
        Row(
          children: [
            Expanded(
              flex: 3,
              child: _ActionButton(
                label: '得点',
                icon: const Icon(Icons.sports_soccer, color: Colors.white, size: 28),
                color: kGreen,
                height: 84,
                fontSize: 22,
                onTap: () => _goal(team, lineup),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 2,
              child: _ActionButton(
                label: '失点',
                icon: const Icon(Icons.sports_soccer, color: Colors.white54, size: 24),
                color: const Color(0xFF475569),
                height: 84,
                fontSize: 18,
                onTap: () => _opponentGoal(team, lineup),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _ActionButton(
                label: '警告',
                icon: const CardIcon(color: Color(0xFFFACC15), size: 22),
                color: const Color(0xFF334155),
                onTap: () => _singlePlayerEvent(team, lineup, MatchEventType.yellow, '警告を受けたのは？'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _ActionButton(
                label: '退場',
                icon: const CardIcon(color: Color(0xFFDC2626), size: 22),
                color: const Color(0xFF334155),
                onTap: () => _singlePlayerEvent(team, lineup, MatchEventType.red, '退場になったのは？'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _ActionButton(
                label: '交代',
                icon: const Icon(Icons.swap_horiz, color: Colors.lightBlueAccent, size: 26),
                color: const Color(0xFF334155),
                onTap: () => _substitution(team, lineup),
              ),
            ),
          ],
        ),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: () =>
                _singlePlayerEvent(team, lineup, MatchEventType.ownGoal, 'オウンゴールしたのは？'),
            child: const Text('オウンゴール（自チーム）', style: TextStyle(color: Colors.white54)),
          ),
        ),
        const SizedBox(height: 8),

        // ログ
        Text('経過', style: TextStyle(color: Colors.white.withValues(alpha: 0.6), fontSize: 13)),
        const SizedBox(height: 4),
        if (events.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: Center(
              child: Text(
                'まだ記録がありません\n上のボタンから付けていきましょう',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white.withValues(alpha: 0.35)),
              ),
            ),
          )
        else
          ...events.map((e) => EventTile(
                team: team,
                event: e,
                onTap: () => _editEvent(team, lineup, e),
              )),
      ],
    );
  }
}

class _ScoreHeader extends StatelessWidget {
  final Team team;
  final Lineup lineup;
  const _ScoreHeader({required this.team, required this.lineup});

  @override
  Widget build(BuildContext context) {
    final r = lineup.record;
    final f = r?.scoreFor ?? 0;
    final a = r?.scoreAgainst ?? 0;
    final opponent = lineup.opponentName.isEmpty ? '相手' : lineup.opponentName;
    return Container(
      color: kCardColor,
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
      child: Row(
        children: [
          Expanded(
            child: Text(team.name,
                textAlign: TextAlign.right,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Colors.white, fontSize: 15)),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text('$f - $a',
                style: const TextStyle(
                    color: Colors.white, fontSize: 36, fontWeight: FontWeight.bold)),
          ),
          Expanded(
            child: Text(opponent,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Colors.white, fontSize: 15)),
          ),
        ],
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  final String label;
  final Widget icon;
  final Color color;
  final double height;
  final double fontSize;
  final VoidCallback onTap;
  const _ActionButton({
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
    this.height = 68,
    this.fontSize = 16,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: SizedBox(
          height: height,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              icon,
              const SizedBox(height: 4),
              Text(label,
                  style: TextStyle(
                      color: Colors.white, fontSize: fontSize, fontWeight: FontWeight.bold)),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatsTab extends StatelessWidget {
  final MatchRecord? record;
  final String teamName;
  final String opponentName;
  final void Function(StatType type, bool mine, int delta) onChange;
  const _StatsTab({
    required this.record,
    required this.teamName,
    required this.opponentName,
    required this.onChange,
  });

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 32),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(teamName,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white70, fontSize: 13)),
            ),
            const SizedBox(width: 80),
            Expanded(
              child: Text(opponentName.isEmpty ? '相手' : opponentName,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white70, fontSize: 13)),
            ),
          ],
        ),
        const SizedBox(height: 4),
        ...StatType.values.map((t) {
          final mine = record?.stat(t, mine: true) ?? 0;
          final theirs = record?.stat(t, mine: false) ?? 0;
          return Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
              child: Row(
                children: [
                  Expanded(child: _counter(mine, (d) => onChange(t, true, d))),
                  SizedBox(
                    width: 80,
                    child: Text(t.label,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.white54, fontSize: 12)),
                  ),
                  Expanded(child: _counter(theirs, (d) => onChange(t, false, d))),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget _counter(int value, ValueChanged<int> onChanged) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        IconButton(
          onPressed: value > 0 ? () => onChanged(-1) : null,
          icon: const Icon(Icons.remove_circle_outline),
          color: Colors.white54,
        ),
        SizedBox(
          width: 28,
          child: Text('$value',
              textAlign: TextAlign.center,
              style: const TextStyle(
                  color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
        ),
        IconButton(
          onPressed: () => onChanged(1),
          icon: const Icon(Icons.add_circle),
          color: kAccent,
          iconSize: 30,
        ),
      ],
    );
  }
}
