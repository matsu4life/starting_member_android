import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/player.dart';
import '../../models/staff.dart';
import '../../viewmodels/app_store.dart';
import '../shared/player_avatar.dart';
import '../lineup/lineup_setup_view.dart';
import '../lineup/lineup_history_view.dart';
import '../match/season_stats_view.dart';
import 'player_edit_view.dart';
import 'staff_edit_view.dart';

class PlayerListView extends StatelessWidget {
  final String teamId;
  const PlayerListView({super.key, required this.teamId});

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final team = store.getTeam(teamId);
    if (team == null) return const SizedBox();

    final sortedPlayers = [...team.players]..sort((a, b) => a.number.compareTo(b.number));

    return Scaffold(
      appBar: AppBar(
        title: Text(team.name),
        actions: [
          IconButton(
            icon: const Icon(Icons.history),
            tooltip: '試合履歴',
            onPressed: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => LineupHistoryView(teamId: teamId))),
          ),
          IconButton(
            icon: const Icon(Icons.leaderboard),
            tooltip: 'シーズン成績',
            onPressed: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => SeasonStatsView(teamId: teamId))),
          ),
          IconButton(
            icon: const Icon(Icons.sports_soccer),
            tooltip: 'スタメン編集',
            onPressed: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => LineupSetupView(teamId: teamId))),
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.add),
            onSelected: (v) {
              if (v == 'player') {
                Navigator.push(context,
                    MaterialPageRoute(builder: (_) => PlayerEditView(teamId: teamId)));
              } else {
                Navigator.push(context,
                    MaterialPageRoute(builder: (_) => StaffEditView(teamId: teamId)));
              }
            },
            itemBuilder: (_) => [
              const PopupMenuItem(value: 'player', child: Text('選手を追加')),
              const PopupMenuItem(value: 'staff', child: Text('スタッフを追加')),
            ],
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        children: [
          // 選手セクション
          _SectionHeader(
            title: '登録選手 ${team.players.length}人',
          ),
          const SizedBox(height: 6),
          if (sortedPlayers.isEmpty)
            _EmptySection(
              icon: Icons.person_outline,
              message: '選手がいません',
              sub: '右上の＋から選手を登録しましょう',
            )
          else
            ...sortedPlayers.map((p) => _PlayerRow(
                  player: p,
                  onTap: () => Navigator.push(context,
                      MaterialPageRoute(builder: (_) => PlayerEditView(teamId: teamId, player: p))),
                )),

          const SizedBox(height: 20),

          // スタッフセクション
          _SectionHeader(title: 'スタッフ'),
          const SizedBox(height: 6),
          if (team.staff.isEmpty)
            _EmptySection(
              icon: Icons.person_outline,
              message: 'スタッフ未登録',
            )
          else
            ...team.staff.map((s) => _StaffRow(
                  staff: s,
                  onTap: () => Navigator.push(context,
                      MaterialPageRoute(builder: (_) => StaffEditView(teamId: teamId, staff: s))),
                )),
          const SizedBox(height: 8),
          // スタッフ追加ボタン
          TextButton.icon(
            onPressed: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => StaffEditView(teamId: teamId))),
            icon: const Icon(Icons.add, size: 16),
            label: const Text('スタッフを追加', style: TextStyle(fontSize: 14)),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 2),
      child: Text(
        title,
        style: TextStyle(
          color: Colors.white.withValues(alpha: 0.5),
          fontSize: 13,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}

class _PlayerRow extends StatelessWidget {
  final Player player;
  final VoidCallback onTap;
  const _PlayerRow({required this.player, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 6),
      child: ListTile(
        leading: PlayerAvatar(player: player),
        title: Row(
          children: [
            Text(player.name, style: const TextStyle(color: Colors.white, fontSize: 15)),
            if (player.isCaptain) ...[
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                decoration: BoxDecoration(
                  color: Colors.amber.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: const Text('C', style: TextStyle(color: Colors.amber, fontSize: 11, fontWeight: FontWeight.bold)),
              ),
            ],
            if (player.isViceCaptain) ...[
              const SizedBox(width: 4),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                decoration: BoxDecoration(
                  color: Colors.amber.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text('VC', style: TextStyle(color: Colors.amber.withValues(alpha: 0.7), fontSize: 10)),
              ),
            ],
          ],
        ),
        subtitle: Text(
          '#${player.number}${player.preferredPositions.isNotEmpty ? '　${player.preferredPositions.map((p) => p.displayName).join(' / ')}' : ''}',
          style: TextStyle(color: Colors.white.withValues(alpha: 0.45), fontSize: 12),
        ),
        trailing: _statusBadge(player.todayStatus),
        onTap: onTap,
      ),
    );
  }

  Widget? _statusBadge(PlayerStatus status) {
    if (status == PlayerStatus.available) return null;
    final (label, color) = switch (status) {
      PlayerStatus.absent => ('欠席', Colors.orange),
      PlayerStatus.injured => ('怪我', Colors.red),
      _ => ('', Colors.grey),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Text(label, style: TextStyle(color: color, fontSize: 11)),
    );
  }
}

class _StaffRow extends StatelessWidget {
  final StaffMember staff;
  final VoidCallback onTap;
  const _StaffRow({required this.staff, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 6),
      child: ListTile(
        leading: StaffAvatar(staff: staff),
        title: Text(staff.name, style: const TextStyle(color: Colors.white, fontSize: 15)),
        subtitle: Text(staff.role, style: TextStyle(color: Colors.white.withValues(alpha: 0.45), fontSize: 12)),
        onTap: onTap,
      ),
    );
  }
}

class _EmptySection extends StatelessWidget {
  final IconData icon;
  final String message;
  final String? sub;
  const _EmptySection({required this.icon, required this.message, this.sub});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 20),
      child: Column(
        children: [
          Icon(icon, size: 36, color: Colors.white.withValues(alpha: 0.2)),
          const SizedBox(height: 8),
          Text(message, style: TextStyle(color: Colors.white.withValues(alpha: 0.4), fontSize: 14)),
          if (sub != null) ...[
            const SizedBox(height: 4),
            Text(sub!, style: TextStyle(color: Colors.white.withValues(alpha: 0.3), fontSize: 12)),
          ],
        ],
      ),
    );
  }
}
