import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../models/lineup.dart';
import '../../viewmodels/app_store.dart';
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
      appBar: AppBar(title: const Text('スタメン履歴')),
      body: history.isEmpty
          ? Center(
              child: Text(
                '保存されたスタメンがありません',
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
            Text(
              '${lineup.assignments.length}人配置',
              style: TextStyle(color: Colors.white.withOpacity(0.4), fontSize: 12),
            ),
            const SizedBox(width: 4),
            Icon(Icons.chevron_right, color: Colors.white.withOpacity(0.3)),
          ],
        ),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => LineupSetupView(
              teamId: teamId,
              existingLineup: lineup,
            ),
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
        content: const Text('このスタメン履歴を削除しますか？'),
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
