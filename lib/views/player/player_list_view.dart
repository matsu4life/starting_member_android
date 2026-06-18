import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/player.dart';
import '../../models/staff.dart';
import '../../viewmodels/app_store.dart';
import '../shared/player_avatar.dart';
import '../lineup/lineup_setup_view.dart';
import '../lineup/lineup_history_view.dart';
import 'player_edit_view.dart';
import 'staff_edit_view.dart';

class PlayerListView extends StatefulWidget {
  final String teamId;
  const PlayerListView({super.key, required this.teamId});

  @override
  State<PlayerListView> createState() => _PlayerListViewState();
}

class _PlayerListViewState extends State<PlayerListView>
    with SingleTickerProviderStateMixin {
  late TabController _tab;

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final team = store.getTeam(widget.teamId);
    if (team == null) return const SizedBox();

    return Scaffold(
      appBar: AppBar(
        title: Text(team.name),
        bottom: TabBar(
          controller: _tab,
          tabs: const [Tab(text: '選手'), Tab(text: 'スタッフ')],
          labelColor: Colors.white,
          indicatorColor: const Color(0xFF2563EB),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.history),
            tooltip: 'スタメン履歴',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => LineupHistoryView(teamId: widget.teamId),
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.sports_soccer),
            tooltip: 'スタメン編集',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => LineupSetupView(teamId: widget.teamId),
              ),
            ),
          ),
        ],
      ),
      body: TabBarView(
        controller: _tab,
        children: [
          _PlayerTab(teamId: widget.teamId, players: team.players),
          _StaffTab(teamId: widget.teamId, staff: team.staff),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          if (_tab.index == 0) {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => PlayerEditView(teamId: widget.teamId)),
            );
          } else {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => StaffEditView(teamId: widget.teamId)),
            );
          }
        },
        child: const Icon(Icons.add),
      ),
    );
  }
}

class _PlayerTab extends StatelessWidget {
  final String teamId;
  final List<Player> players;
  const _PlayerTab({required this.teamId, required this.players});

  @override
  Widget build(BuildContext context) {
    if (players.isEmpty) {
      return Center(
        child: Text('選手を追加してください',
            style: TextStyle(color: Colors.white.withOpacity(0.5))),
      );
    }
    final sorted = [...players]..sort((a, b) => a.number.compareTo(b.number));
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: sorted.length,
      itemBuilder: (_, i) {
        final p = sorted[i];
        return Card(
          margin: const EdgeInsets.only(bottom: 8),
          child: ListTile(
            leading: PlayerAvatar(player: p),
            title: Row(
              children: [
                Text(p.name, style: const TextStyle(color: Colors.white)),
                if (p.isCaptain) ...[
                  const SizedBox(width: 6),
                  const Text('C', style: TextStyle(color: Colors.amber, fontWeight: FontWeight.bold)),
                ],
                if (p.isViceCaptain) ...[
                  const SizedBox(width: 4),
                  Text('VC', style: TextStyle(color: Colors.amber.withOpacity(0.7), fontSize: 12)),
                ],
              ],
            ),
            subtitle: Text(
              '#${p.number}  ${p.preferredPositions.map((pos) => pos.displayName).join(' / ')}',
              style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 12),
            ),
            trailing: _statusBadge(p.todayStatus),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => PlayerEditView(teamId: teamId, player: p),
              ),
            ),
          ),
        );
      },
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
        color: color.withOpacity(0.2),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.5)),
      ),
      child: Text(label, style: TextStyle(color: color, fontSize: 11)),
    );
  }
}

class _StaffTab extends StatelessWidget {
  final String teamId;
  final List<StaffMember> staff;
  const _StaffTab({required this.teamId, required this.staff});

  @override
  Widget build(BuildContext context) {
    if (staff.isEmpty) {
      return Center(
        child: Text('スタッフを追加してください',
            style: TextStyle(color: Colors.white.withOpacity(0.5))),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: staff.length,
      itemBuilder: (_, i) {
        final s = staff[i];
        return Card(
          margin: const EdgeInsets.only(bottom: 8),
          child: ListTile(
            leading: StaffAvatar(staff: s),
            title: Text(s.name, style: const TextStyle(color: Colors.white)),
            subtitle: Text(s.role,
                style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 12)),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => StaffEditView(teamId: teamId, staff: s),
              ),
            ),
          ),
        );
      },
    );
  }
}
