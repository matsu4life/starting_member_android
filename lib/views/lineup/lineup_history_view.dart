import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../models/lineup.dart';
import '../../models/match_record.dart';
import '../../viewmodels/app_store.dart';
import '../match/match_detail_view.dart';
import '../match/match_widgets.dart';
import 'lineup_setup_view.dart';

class LineupHistoryView extends StatelessWidget {
  final String teamId;
  const LineupHistoryView({super.key, required this.teamId});

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final team = store.getTeam(teamId);
    if (team == null) return const SizedBox();

    final history = team.lineupHistory;

    return Scaffold(
      appBar: AppBar(title: const Text('試合履歴')),
      body: history.isEmpty
          ? Center(
              child: Text(
                '保存された試合がありません',
                style: TextStyle(color: Colors.white.withOpacity(0.5)),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: history.length,
              itemBuilder: (_, i) => _HistoryCard(
                teamId: teamId,
                lineup: history[i],
              ),
            ),
    );
  }
}

class _HistoryCard extends StatelessWidget {
  final String teamId;
  final Lineup lineup;
  const _HistoryCard({required this.teamId, required this.lineup});

  @override
  Widget build(BuildContext context) {
    final dateStr = DateFormat('yyyy/MM/dd').format(lineup.date);
    final record = lineup.record;
    final played = record != null && record.isPlayed;

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        leading: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: const Color(0xFF166534),
            borderRadius: BorderRadius.circular(8),
          ),
          alignment: Alignment.center,
          child: const Icon(Icons.sports_soccer, color: Colors.white, size: 22),
        ),
        title: Text(
          lineup.opponentName.isEmpty ? '（対戦相手未設定）' : 'vs ${lineup.opponentName}',
          style: const TextStyle(color: Colors.white),
        ),
        subtitle: Text(
          '$dateStr  ${lineup.formation.name}  ${lineup.gameFormat.label}',
          style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 12),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (played) _ScoreBadge(record: record) else
              Text(
                '${lineup.assignments.length}人配置',
                style: TextStyle(color: Colors.white.withOpacity(0.4), fontSize: 12),
              ),
            PopupMenuButton<String>(
              icon: Icon(Icons.more_vert, color: Colors.white.withOpacity(0.4)),
              onSelected: (v) {
                if (v == 'lineup') {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => LineupSetupView(teamId: teamId, existingLineup: lineup),
                    ),
                  );
                } else if (v == 'delete') {
                  _confirmDelete(context);
                }
              },
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'lineup', child: Text('スタメンを編集')),
                PopupMenuItem(value: 'delete', child: Text('削除', style: TextStyle(color: Colors.red))),
              ],
            ),
          ],
        ),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => MatchDetailView(teamId: teamId, lineupId: lineup.id),
          ),
        ),
        onLongPress: () => _confirmDelete(context),
      ),
    );
  }

  void _confirmDelete(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('履歴を削除'),
        content: const Text('この試合（スタメンと試合記録）を削除しますか？'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('キャンセル')),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              context.read<AppStore>().deleteLineup(teamId, lineup.id);
            },
            child: const Text('削除', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}

class _ScoreBadge extends StatelessWidget {
  final MatchRecord record;
  const _ScoreBadge({required this.record});

  @override
  Widget build(BuildContext context) {
    final color = record.result > 0
        ? kGreen
        : record.result < 0
            ? const Color(0xFFDC2626)
            : const Color(0xFF64748B);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(8)),
      child: Text(
        '${record.scoreFor} - ${record.scoreAgainst}',
        style: const TextStyle(
            color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
      ),
    );
  }
}
