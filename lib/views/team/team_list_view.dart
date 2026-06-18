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
        title: const Text('StartingMember'),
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
              padding: const EdgeInsets.all(16),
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
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => PlayerListView(teamId: team.id)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              _TeamIcon(team: team),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      team.name,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '選手 ${team.players.length}人  スタッフ ${team.staff.length}人',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.5),
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: Colors.white.withOpacity(0.3)),
            ],
          ),
        ),
      ),
    );
  }
}

class _TeamIcon extends StatelessWidget {
  final Team team;
  const _TeamIcon({required this.team});

  @override
  Widget build(BuildContext context) {
    if (team.emblemData != null) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Image.memory(team.emblemData!, width: 48, height: 48, fit: BoxFit.cover),
      );
    }
    final color = _hexColor(team.jerseyPrimaryHex);
    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(8),
      ),
      alignment: Alignment.center,
      child: Text(
        team.flagEmoji ?? (team.name.isNotEmpty ? team.name[0] : '?'),
        style: const TextStyle(fontSize: 24),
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
          Icon(Icons.group_add, size: 64, color: Colors.white.withOpacity(0.3)),
          const SizedBox(height: 16),
          Text(
            'チームを追加してください',
            style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 16),
          ),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: onAdd,
            icon: const Icon(Icons.add),
            label: const Text('チームを作成'),
          ),
        ],
      ),
    );
  }
}
