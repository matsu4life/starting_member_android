import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/match_record.dart';
import '../../models/season_stats.dart';
import '../../models/team.dart';
import '../../viewmodels/app_store.dart';
import 'match_widgets.dart';

/// 記録した試合から、シーズンの成績・得点者・アシストなどを集計して表示する。
class SeasonStatsView extends StatefulWidget {
  final String teamId;
  const SeasonStatsView({super.key, required this.teamId});

  @override
  State<SeasonStatsView> createState() => _SeasonStatsViewState();
}

class _SeasonStatsViewState extends State<SeasonStatsView> {
  int _startMonth = 4; // 4=年度（4月始まり） / 1=暦年
  int? _season;
  final Set<MatchKind> _kinds = {...MatchKind.values};
  int _sortColumn = 5; // 得点
  bool _ascending = false;

  int _value(PlayerSeasonStat p, int col) {
    switch (col) {
      case 0:
        return p.number;
      case 2:
        return p.appearances;
      case 3:
        return p.starts;
      case 4:
        return p.minutes;
      case 5:
        return p.goals;
      case 6:
        return p.assists;
      case 7:
        return p.yellows;
      case 8:
        return p.reds;
      default:
        return 0;
    }
  }

  @override
  Widget build(BuildContext context) {
    final team = context.watch<AppStore>().getTeam(widget.teamId);
    if (team == null) return const SizedBox();

    final seasons = seasonsWithRecords(team, _startMonth);
    final season = (_season != null && seasons.contains(_season))
        ? _season!
        : (seasons.isEmpty ? null : seasons.first);

    return Scaffold(
      appBar: AppBar(title: const Text('シーズン成績')),
      body: season == null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Text(
                  '記録した試合がまだありません。\n試合を記録すると、ここに得点・アシスト・\n出場などの通算成績が集まります。',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white.withValues(alpha: 0.4), height: 1.6),
                ),
              ),
            )
          : _body(team, seasons, season),
    );
  }

  Widget _body(Team team, List<int> seasons, int season) {
    final summary = summarize(
      team,
      season: season,
      startMonth: _startMonth,
      kinds: _kinds,
    );
    final players = [...summary.players]..sort((a, b) {
        final c = _value(a, _sortColumn).compareTo(_value(b, _sortColumn));
        if (c != 0) return _ascending ? c : -c;
        return a.number.compareTo(b.number);
      });

    PlayerSeasonStat? top(int Function(PlayerSeasonStat) f) {
      PlayerSeasonStat? best;
      for (final p in summary.players) {
        if (f(p) > 0 && (best == null || f(p) > f(best))) best = p;
      }
      return best;
    }

    final topScorer = top((p) => p.goals);
    final topAssist = top((p) => p.assists);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
      children: [
        // シーズン選択
        Row(
          children: [
            DropdownButton<int>(
              value: season,
              dropdownColor: kCardColor,
              items: seasons
                  .map((s) => DropdownMenuItem(
                        value: s,
                        child: Text(seasonLabel(s, _startMonth),
                            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      ))
                  .toList(),
              onChanged: (v) => setState(() => _season = v),
            ),
            const Spacer(),
            SegmentedButton<int>(
              segments: const [
                ButtonSegment(value: 4, label: Text('年度')),
                ButtonSegment(value: 1, label: Text('暦年')),
              ],
              selected: {_startMonth},
              showSelectedIcon: false,
              onSelectionChanged: (v) => setState(() {
                _startMonth = v.first;
                _season = null;
              }),
            ),
          ],
        ),
        Wrap(
          spacing: 8,
          children: MatchKind.values
              .map((k) => FilterChip(
                    label: Text(k.label),
                    selected: _kinds.contains(k),
                    onSelected: (on) => setState(() {
                      if (on) {
                        _kinds.add(k);
                      } else if (_kinds.length > 1) {
                        _kinds.remove(k);
                      }
                    }),
                  ))
              .toList(),
        ),
        const SizedBox(height: 12),

        // チーム成績
        Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _big('${summary.matches}', '試合'),
                _big('${summary.wins}-${summary.draws}-${summary.losses}', '勝-分-敗'),
                _big('${summary.goalsFor}', '得点'),
                _big('${summary.goalsAgainst}', '失点'),
                _big(summary.goalDiff > 0 ? '+${summary.goalDiff}' : '${summary.goalDiff}', '得失点差'),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),

        // 得点王・アシスト王
        Row(
          children: [
            Expanded(
              child: _leader('得点王', topScorer, topScorer?.goals, '点',
                  Icons.sports_soccer),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _leader('アシスト王', topAssist, topAssist?.assists, 'A',
                  Icons.assistant),
            ),
          ],
        ),
        const SizedBox(height: 16),

        Text('選手成績（見出しタップで並べ替え）',
            style: TextStyle(color: Colors.white.withValues(alpha: 0.5), fontSize: 12)),
        const SizedBox(height: 4),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: DataTable(
            sortColumnIndex: _sortColumn == 1 ? null : _sortColumn,
            sortAscending: _ascending,
            columnSpacing: 18,
            horizontalMargin: 8,
            headingRowHeight: 40,
            dataRowMinHeight: 40,
            dataRowMaxHeight: 44,
            columns: [
              _col('背', 0, numeric: true),
              const DataColumn(label: Text('名前')),
              _col('出場', 2),
              _col('先発', 3),
              _col('分', 4),
              _col('得点', 5),
              _col('A', 6),
              _col('警告', 7),
              _col('退場', 8),
            ],
            rows: players
                .map((p) => DataRow(cells: [
                      DataCell(Text('${p.number}')),
                      DataCell(Text(p.name)),
                      DataCell(Text('${p.appearances}')),
                      DataCell(Text('${p.starts}')),
                      DataCell(Text('${p.minutes}')),
                      DataCell(_hl(p.goals)),
                      DataCell(_hl(p.assists)),
                      DataCell(Text('${p.yellows}')),
                      DataCell(Text('${p.reds}')),
                    ]))
                .toList(),
          ),
        ),
      ],
    );
  }

  DataColumn _col(String label, int index, {bool numeric = true}) => DataColumn(
        label: Text(label),
        numeric: numeric,
        onSort: (c, asc) => setState(() {
          _sortColumn = c;
          _ascending = asc;
        }),
      );

  Widget _hl(int v) => Text(
        '$v',
        style: TextStyle(
          color: v > 0 ? Colors.white : Colors.white38,
          fontWeight: v > 0 ? FontWeight.bold : FontWeight.normal,
        ),
      );

  Widget _big(String value, String label) => Column(
        children: [
          Text(value,
              style: const TextStyle(
                  color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 2),
          Text(label, style: const TextStyle(color: Colors.white54, fontSize: 11)),
        ],
      );

  Widget _leader(
      String title, PlayerSeasonStat? p, int? n, String unit, IconData icon) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Icon(icon, color: Colors.amberAccent, size: 22),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(color: Colors.white54, fontSize: 11)),
                  Text(
                    p == null ? '—' : '#${p.number} ${p.name}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white, fontSize: 14),
                  ),
                ],
              ),
            ),
            if (n != null)
              Text('$n$unit',
                  style: const TextStyle(
                      color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }
}
