import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/team.dart';
import '../../viewmodels/app_store.dart';
import '../player/player_list_view.dart';
import 'team_edit_view.dart';

class TeamListView extends StatelessWidget {
  const TeamListView({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final teams = store.teams;

    return Scaffold(
      appBar: AppBar(
        title: const Text('チーム一覧'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () => _addTeam(context),
          ),
        ],
      ),
      body: teams.isEmpty
          ? _EmptyState(onAdd: () => _addTeam(context))
          : ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              itemCount: teams.length,
              itemBuilder: (_, i) => _TeamCard(team: teams[i]),
            ),
    );
  }

  void _addTeam(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const TeamEditView()),
    );
  }
}

class _TeamCard extends StatelessWidget {
  final Team team;
  const _TeamCard({required this.team});

  @override
  Widget build(BuildContext context) {
    final primaryColor = _hexColor(team.jerseyPrimaryHex);

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => PlayerListView(teamId: team.id)),
        ),
        child: Row(
          children: [
            // iOSの左端カラーバー
            Container(
              width: 4,
              height: 64,
              decoration: BoxDecoration(
                color: primaryColor,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(12),
                  bottomLeft: Radius.circular(12),
                ),
              ),
            ),
            const SizedBox(width: 10),
            // チームアイコン
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: primaryColor.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(10),
              ),
              alignment: Alignment.center,
              child: _teamIcon(team, primaryColor),
            ),
            const SizedBox(width: 12),
            // チーム名・人数
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    team.name,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${team.players.length}人登録'
                    '${team.staff.isNotEmpty ? '　スタッフ${team.staff.length}人' : ''}',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.5),
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            // 設定ボタン
            IconButton(
              icon: Icon(Icons.settings_outlined, color: Colors.white.withValues(alpha: 0.4)),
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => TeamEditView(team: team)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _teamIcon(Team team, Color primaryColor) {
    if (team.emblemData != null) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Image.memory(team.emblemData!, width: 36, height: 36, fit: BoxFit.cover),
      );
    }
    if (team.flagEmoji != null) {
      return Text(team.flagEmoji!, style: const TextStyle(fontSize: 22));
    }
    return Text(
      team.name.isNotEmpty ? team.name[0] : '?',
      style: TextStyle(
        color: primaryColor,
        fontSize: 20,
        fontWeight: FontWeight.bold,
      ),
    );
  }

  Color _hexColor(String hex) {
    try {
      return Color(int.parse('FF$hex', radix: 16));
    } catch (_) {
      return const Color(0xFF2563EB);
    }
  }
}

class _EmptyState extends StatelessWidget {
  final VoidCallback onAdd;
  const _EmptyState({required this.onAdd});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.sports_soccer, size: 64, color: Colors.white.withValues(alpha: 0.25)),
          const SizedBox(height: 16),
          Text(
            'チームがありません',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.6),
              fontSize: 17,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '右上の＋からチームを作りましょう',
            style: TextStyle(color: Colors.white.withValues(alpha: 0.4), fontSize: 13),
          ),
          const SizedBox(height: 28),
          FilledButton.icon(
            onPressed: onAdd,
            icon: const Icon(Icons.add),
            label: const Text('チームを作る'),
          ),
        ],
      ),
    );
  }
}
