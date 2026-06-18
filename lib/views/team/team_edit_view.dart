import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/team.dart';
import '../../viewmodels/app_store.dart';

class TeamEditView extends StatefulWidget {
  final Team? team;
  const TeamEditView({super.key, this.team});

  @override
  State<TeamEditView> createState() => _TeamEditViewState();
}

class _TeamEditViewState extends State<TeamEditView> {
  late TextEditingController _nameCtrl;
  late String _primaryHex;
  late String _secondaryHex;
  late String _pantsHex;
  late String _sockHex;
  late JerseyPattern _pattern;

  bool get _isEditing => widget.team != null;

  @override
  void initState() {
    super.initState();
    final t = widget.team;
    _nameCtrl = TextEditingController(text: t?.name ?? '');
    _primaryHex = t?.jerseyPrimaryHex ?? '2563EB';
    _secondaryHex = t?.jerseySecondaryHex ?? 'FFFFFF';
    _pantsHex = t?.jerseyPantsHex ?? '1D4ED8';
    _sockHex = t?.jerseySockHex ?? 'FFFFFF';
    _pattern = t?.jerseyPattern ?? JerseyPattern.solid;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) return;

    final store = context.read<AppStore>();
    if (_isEditing) {
      final updated = widget.team!
        ..name = name
        ..jerseyPrimaryHex = _primaryHex
        ..jerseySecondaryHex = _secondaryHex
        ..jerseyPantsHex = _pantsHex
        ..jerseySockHex = _sockHex
        ..jerseyPattern = _pattern;
      await store.updateTeam(updated);
    } else {
      final team = Team(name: name)
        ..jerseyPrimaryHex = _primaryHex
        ..jerseySecondaryHex = _secondaryHex
        ..jerseyPantsHex = _pantsHex
        ..jerseySockHex = _sockHex
        ..jerseyPattern = _pattern;
      await store.addTeam(team);
    }
    if (mounted) Navigator.pop(context);
  }

  Future<void> _delete() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('チームを削除'),
        content: const Text('このチームと全データを削除しますか？'),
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
      await context.read<AppStore>().deleteTeam(widget.team!.id);
      if (mounted) Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'チーム編集' : 'チーム作成'),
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
          _section('チーム名', TextField(
            controller: _nameCtrl,
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              filled: true,
              fillColor: const Color(0xFF1E293B),
              hintText: 'チーム名を入力',
              hintStyle: TextStyle(color: Colors.white.withOpacity(0.4)),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide.none,
              ),
            ),
          )),
          const SizedBox(height: 24),
          _section('ユニフォームカラー', Column(children: [
            _colorRow('メイン', _primaryHex, (v) => setState(() => _primaryHex = v)),
            _colorRow('サブ', _secondaryHex, (v) => setState(() => _secondaryHex = v)),
            _colorRow('パンツ', _pantsHex, (v) => setState(() => _pantsHex = v)),
            _colorRow('ソックス', _sockHex, (v) => setState(() => _sockHex = v)),
          ])),
          if (_isEditing) ...[
            const SizedBox(height: 32),
            TextButton(
              onPressed: _delete,
              child: const Text('チームを削除', style: TextStyle(color: Colors.red)),
            ),
          ],
        ],
      ),
    );
  }

  Widget _section(String label, Widget child) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(color: Colors.white.withOpacity(0.6), fontSize: 13)),
        const SizedBox(height: 8),
        child,
      ],
    );
  }

  Widget _colorRow(String label, String hex, ValueChanged<String> onChanged) {
    Color color;
    try {
      color = Color(int.parse('FF$hex', radix: 16));
    } catch (_) {
      color = Colors.grey;
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white24),
            ),
          ),
          const SizedBox(width: 12),
          Text(label, style: const TextStyle(color: Colors.white70)),
          const SizedBox(width: 12),
          Expanded(
            child: TextField(
              controller: TextEditingController(text: hex),
              style: const TextStyle(color: Colors.white, fontFamily: 'monospace'),
              decoration: InputDecoration(
                filled: true,
                fillColor: const Color(0xFF1E293B),
                prefixText: '#',
                prefixStyle: const TextStyle(color: Colors.white54),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide.none,
                ),
                isDense: true,
              ),
              onChanged: onChanged,
              maxLength: 6,
              buildCounter: (_, {required currentLength, required isFocused, maxLength}) => null,
            ),
          ),
        ],
      ),
    );
  }
}
