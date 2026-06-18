import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../models/player.dart';
import '../../viewmodels/app_store.dart';
import '../shared/player_avatar.dart';

class PlayerEditView extends StatefulWidget {
  final String teamId;
  final Player? player;
  const PlayerEditView({super.key, required this.teamId, this.player});

  @override
  State<PlayerEditView> createState() => _PlayerEditViewState();
}

class _PlayerEditViewState extends State<PlayerEditView> {
  late TextEditingController _nameCtrl;
  late TextEditingController _numberCtrl;
  late TextEditingController _noteCtrl;
  late List<Position> _positions;
  late bool _isCaptain;
  late bool _isViceCaptain;
  late PlayerStatus _status;
  late Player _working;

  bool get _isEditing => widget.player != null;

  @override
  void initState() {
    super.initState();
    final p = widget.player;
    _working = p?.copyWith() ??
        Player(name: '', number: 1);
    _nameCtrl = TextEditingController(text: _working.name);
    _numberCtrl = TextEditingController(text: '${_working.number}');
    _noteCtrl = TextEditingController(text: _working.note);
    _positions = List.from(_working.preferredPositions);
    _isCaptain = _working.isCaptain;
    _isViceCaptain = _working.isViceCaptain;
    _status = _working.todayStatus;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _numberCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto(ImageSource source) async {
    final picker = ImagePicker();
    final xfile = await picker.pickImage(source: source, imageQuality: 85);
    if (xfile == null) return;
    final bytes = await xfile.readAsBytes();
    setState(() {
      _working = _working.copyWith(
        photoData: bytes,
        originalPhotoData: bytes,
      );
    });
  }

  Future<void> _save() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('選手名を入力してください')),
      );
      return;
    }
    final number = int.tryParse(_numberCtrl.text.trim()) ?? 1;

    final saved = _working.copyWith(
      name: name,
      number: number,
      preferredPositions: _positions,
      isCaptain: _isCaptain,
      isViceCaptain: _isViceCaptain,
      note: _noteCtrl.text.trim(),
      todayStatus: _status,
    );

    final store = context.read<AppStore>();
    if (_isEditing) {
      await store.updatePlayer(widget.teamId, saved);
    } else {
      await store.addPlayer(widget.teamId, saved);
    }
    if (mounted) Navigator.pop(context);
  }

  Future<void> _delete() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('選手を削除'),
        content: Text('${_working.name} を削除しますか？'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('キャンセル')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('削除', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    if (confirm == true && mounted) {
      await context.read<AppStore>().deletePlayer(widget.teamId, _working.id);
      if (mounted) Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? '選手編集' : '選手追加'),
        actions: [
          TextButton(
            onPressed: _save,
            child: const Text('保存', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // 写真
          Center(
            child: GestureDetector(
              onTap: _showPhotoOptions,
              child: Stack(
                children: [
                  PlayerAvatar(player: _working, size: 80),
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: const BoxDecoration(
                        color: Color(0xFF2563EB),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.camera_alt, size: 16, color: Colors.white),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),

          // 名前
          _label('名前'),
          TextField(
            controller: _nameCtrl,
            style: const TextStyle(color: Colors.white),
            decoration: _inputDeco('例：山田 太郎'),
          ),
          const SizedBox(height: 16),

          // 背番号
          _label('背番号'),
          TextField(
            controller: _numberCtrl,
            keyboardType: TextInputType.number,
            style: const TextStyle(color: Colors.white),
            decoration: _inputDeco('1'),
          ),
          const SizedBox(height: 16),

          // ポジション
          _label('ポジション'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: Position.values.map((pos) {
              final selected = _positions.contains(pos);
              return FilterChip(
                label: Text(pos.displayName),
                selected: selected,
                onSelected: (v) {
                  setState(() {
                    if (v) {
                      _positions.add(pos);
                    } else {
                      _positions.remove(pos);
                    }
                  });
                },
                selectedColor: const Color(0xFF2563EB),
                checkmarkColor: Colors.white,
                labelStyle: TextStyle(
                  color: selected ? Colors.white : Colors.white70,
                  fontSize: 12,
                ),
                backgroundColor: const Color(0xFF1E293B),
              );
            }).toList(),
          ),
          const SizedBox(height: 16),

          // キャプテン
          SwitchListTile(
            title: const Text('キャプテン', style: TextStyle(color: Colors.white)),
            value: _isCaptain,
            onChanged: (v) => setState(() => _isCaptain = v),
            tileColor: const Color(0xFF1E293B),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          ),
          const SizedBox(height: 8),
          SwitchListTile(
            title: const Text('副キャプテン', style: TextStyle(color: Colors.white)),
            value: _isViceCaptain,
            onChanged: (v) => setState(() => _isViceCaptain = v),
            tileColor: const Color(0xFF1E293B),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          ),
          const SizedBox(height: 16),

          // 当日ステータス
          _label('当日ステータス'),
          SegmentedButton<PlayerStatus>(
            segments: const [
              ButtonSegment(value: PlayerStatus.available, label: Text('出場可')),
              ButtonSegment(value: PlayerStatus.absent, label: Text('欠席')),
              ButtonSegment(value: PlayerStatus.injured, label: Text('怪我')),
            ],
            selected: {_status},
            onSelectionChanged: (s) => setState(() => _status = s.first),
          ),
          const SizedBox(height: 16),

          // メモ
          _label('メモ'),
          TextField(
            controller: _noteCtrl,
            maxLines: 3,
            style: const TextStyle(color: Colors.white),
            decoration: _inputDeco(''),
          ),

          if (_isEditing) ...[
            const SizedBox(height: 32),
            TextButton(
              onPressed: _delete,
              child: const Text('選手を削除', style: TextStyle(color: Colors.red)),
            ),
          ],
        ],
      ),
    );
  }

  void _showPhotoOptions() {
    showModalBottomSheet(
      context: context,
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt),
              title: const Text('カメラで撮影'),
              onTap: () {
                Navigator.pop(context);
                _pickPhoto(ImageSource.camera);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('フォトライブラリから選択'),
              onTap: () {
                Navigator.pop(context);
                _pickPhoto(ImageSource.gallery);
              },
            ),
            if (_working.photoData != null)
              ListTile(
                leading: const Icon(Icons.delete, color: Colors.red),
                title: const Text('写真を削除', style: TextStyle(color: Colors.red)),
                onTap: () {
                  Navigator.pop(context);
                  setState(() {
                    _working = _working.copyWith(photoData: null, originalPhotoData: null);
                  });
                },
              ),
          ],
        ),
      ),
    );
  }

  Widget _label(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(text, style: TextStyle(color: Colors.white.withOpacity(0.6), fontSize: 13)),
    );
  }

  InputDecoration _inputDeco(String hint) {
    return InputDecoration(
      filled: true,
      fillColor: const Color(0xFF1E293B),
      hintText: hint,
      hintStyle: TextStyle(color: Colors.white.withOpacity(0.3)),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide.none,
      ),
    );
  }
}
