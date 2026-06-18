import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import '../../models/team.dart';
import '../../viewmodels/app_store.dart';
import '../player/player_list_view.dart';
import '../shared/jersey_view.dart';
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
            icon: const Icon(Icons.image_outlined),
            tooltip: '背景設定',
            onPressed: () => _showBgMenu(context, store),
          ),
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const TeamEditView()),
            ),
          ),
        ],
      ),
      body: Stack(
        children: [
          // 背景画像
          if (store.backgroundImageData != null)
            Positioned.fill(
              child: Opacity(
                opacity: store.backgroundOpacity,
                child: Transform.scale(
                  scale: store.backgroundScale,
                  child: Image.memory(
                    store.backgroundImageData!,
                    fit: BoxFit.cover,
                  ),
                ),
              ),
            ),
          // コンテンツ
          teams.isEmpty
              ? _EmptyState(onAdd: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const TeamEditView()),
                  ))
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  itemCount: teams.length,
                  itemBuilder: (_, i) => _TeamCard(team: teams[i]),
                ),
        ],
      ),
    );
  }

  void _showBgMenu(BuildContext context, AppStore store) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1E293B),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) => _BgSettingsSheet(store: store),
    );
  }
}

class _BgSettingsSheet extends StatefulWidget {
  final AppStore store;
  const _BgSettingsSheet({required this.store});

  @override
  State<_BgSettingsSheet> createState() => _BgSettingsSheetState();
}

class _BgSettingsSheetState extends State<_BgSettingsSheet> {
  late double _opacity;
  late double _scale;

  @override
  void initState() {
    super.initState();
    _opacity = widget.store.backgroundOpacity;
    _scale = widget.store.backgroundScale;
  }

  @override
  Widget build(BuildContext context) {
    final hasBg = widget.store.backgroundImageData != null;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.white24,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Text('背景設定', style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w600)),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.photo_library_outlined),
                  label: Text(hasBg ? '背景を変更' : '背景を設定'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: const BorderSide(color: Colors.white24),
                  ),
                  onPressed: () => _pickImage(context),
                ),
              ),
              if (hasBg) ...[
                const SizedBox(width: 12),
                OutlinedButton.icon(
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('削除'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.red,
                    side: BorderSide(color: Colors.red.withValues(alpha: 0.38)),
                  ),
                  onPressed: () {
                    widget.store.removeBackgroundImage();
                    Navigator.pop(context);
                  },
                ),
              ],
            ],
          ),
          if (hasBg) ...[
            const SizedBox(height: 20),
            Text('透明度　${(_opacity * 100).round()}%',
                style: TextStyle(color: Colors.white.withValues(alpha: 0.7), fontSize: 13)),
            Slider(
              value: _opacity,
              min: 0.05,
              max: 0.9,
              divisions: 17,
              onChanged: (v) {
                setState(() => _opacity = v);
                widget.store.saveBackgroundSettings(opacity: v);
              },
            ),
            Text('拡大　${(_scale * 100).round()}%',
                style: TextStyle(color: Colors.white.withValues(alpha: 0.7), fontSize: 13)),
            Slider(
              value: _scale,
              min: 1.0,
              max: 2.0,
              divisions: 10,
              onChanged: (v) {
                setState(() => _scale = v);
                widget.store.saveBackgroundSettings(scale: v);
              },
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _pickImage(BuildContext context) async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery, imageQuality: 80);
    if (picked == null) return;
    final bytes = await picked.readAsBytes();
    await widget.store.saveBackgroundImage(Uint8List.fromList(bytes));
    if (context.mounted) Navigator.pop(context);
  }
}

class _TeamCard extends StatelessWidget {
  final Team team;
  const _TeamCard({required this.team});

  @override
  Widget build(BuildContext context) {
    final primaryColor = hexToColor(team.jerseyPrimaryHex);
    final secondaryColor = hexToColor(team.jerseySecondaryHex);
    final pantsColor = hexToColor(team.jerseyPantsHex);

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Stack(
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => PlayerListView(teamId: team.id)),
            ),
            child: IntrinsicHeight(
             child: Row(
          children: [
            // iOSの左端カラーバー
            Container(
              width: 4,
              decoration: BoxDecoration(
                color: primaryColor,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(12),
                  bottomLeft: Radius.circular(12),
                ),
              ),
            ),
            const SizedBox(width: 10),
            // ユニフォームアイコン
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: SizedBox(
              width: 52,
              child: Center(
                child: team.emblemData != null
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.memory(team.emblemData!, width: 44, height: 44, fit: BoxFit.cover),
                      )
                    : UniformView(
                        primaryColor: primaryColor,
                        secondaryColor: secondaryColor,
                        pattern: team.jerseyPattern,
                        pantsColor: pantsColor,
                        size: 48,
                      ),
              ),
             ),
            ),
            const SizedBox(width: 10),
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
            // ギアアイコンの余白用スペース
            const SizedBox(width: 56),
          ],
        ),
       ),
      ),
          // ギアアイコンをStackの上に重ねてタップ領域を独立させる
          Positioned(
            right: 0,
            top: 0,
            bottom: 0,
            width: 56,
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: const BorderRadius.only(
                  topRight: Radius.circular(12),
                  bottomRight: Radius.circular(12),
                ),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => TeamEditView(team: team)),
                ),
                child: Icon(Icons.settings_outlined,
                    color: Colors.white.withValues(alpha: 0.4)),
              ),
            ),
          ),
        ],
      ),
    );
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
