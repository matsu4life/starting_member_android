import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/team.dart';
import '../../viewmodels/app_store.dart';
import '../shared/jersey_view.dart';

// 主要な国旗絵文字とラベル
const _flagPresets = [
  ('🇯🇵', '日本'), ('🇺🇸', 'USA'), ('🇬🇧', 'UK'), ('🇩🇪', 'ドイツ'),
  ('🇫🇷', 'フランス'), ('🇪🇸', 'スペイン'), ('🇮🇹', 'イタリア'), ('🇧🇷', 'ブラジル'),
  ('🇦🇷', 'アルゼンチン'), ('🇳🇱', 'オランダ'), ('🇵🇹', 'ポルトガル'), ('🇧🇪', 'ベルギー'),
  ('🇰🇷', '韓国'), ('🇨🇳', '中国'), ('🇦🇺', 'オーストラリア'), ('🇨🇦', 'カナダ'),
  ('🇲🇽', 'メキシコ'), ('🇺🇾', 'ウルグアイ'), ('🇨🇭', 'スイス'), ('🇸🇪', 'スウェーデン'),
  ('🌍', '地球'), ('⭐', '星'), ('🔥', '炎'), ('⚡', '雷'),
];

class TeamEditView extends StatefulWidget {
  final Team? team;
  const TeamEditView({super.key, this.team});

  @override
  State<TeamEditView> createState() => _TeamEditViewState();
}

class _TeamEditViewState extends State<TeamEditView> {
  late TextEditingController _nameCtrl;
  late TextEditingController _primaryCtrl;
  late TextEditingController _secondaryCtrl;
  late TextEditingController _pantsCtrl;
  late String _primaryHex;
  late String _secondaryHex;
  late String _pantsHex;
  late JerseyPattern _pattern;
  String? _flagEmoji;

  bool get _isEditing => widget.team != null;

  @override
  void initState() {
    super.initState();
    final t = widget.team;
    _nameCtrl = TextEditingController(text: t?.name ?? '');
    _primaryHex = t?.jerseyPrimaryHex ?? '2563EB';
    _secondaryHex = t?.jerseySecondaryHex ?? 'FFFFFF';
    _pantsHex = t?.jerseyPantsHex ?? '1D4ED8';
    _pattern = t?.jerseyPattern ?? JerseyPattern.solid;
    _flagEmoji = t?.flagEmoji;
    _primaryCtrl = TextEditingController(text: _primaryHex);
    _secondaryCtrl = TextEditingController(text: _secondaryHex);
    _pantsCtrl = TextEditingController(text: _pantsHex);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _primaryCtrl.dispose();
    _secondaryCtrl.dispose();
    _pantsCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('チーム名を入力してください')),
      );
      return;
    }

    final store = context.read<AppStore>();
    if (_isEditing) {
      final updated = widget.team!
        ..name = name
        ..jerseyPrimaryHex = _primaryHex
        ..jerseySecondaryHex = _secondaryHex
        ..jerseyPantsHex = _pantsHex
        ..jerseyPattern = _pattern
        ..flagEmoji = _flagEmoji;
      await store.updateTeam(updated);
    } else {
      final team = Team(name: name)
        ..jerseyPrimaryHex = _primaryHex
        ..jerseySecondaryHex = _secondaryHex
        ..jerseyPantsHex = _pantsHex
        ..jerseyPattern = _pattern
        ..flagEmoji = _flagEmoji;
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
    final primary = hexToColor(_primaryHex);
    final secondary = hexToColor(_secondaryHex);
    final pants = hexToColor(_pantsHex);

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
          // ユニフォームプレビュー
          Center(
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 32),
              margin: const EdgeInsets.only(bottom: 24),
              decoration: BoxDecoration(
                color: const Color(0xFF1E293B),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  UniformView(
                    primaryColor: primary,
                    secondaryColor: secondary,
                    pattern: _pattern,
                    pantsColor: pants,
                    size: 110,
                  ),
                  if (_flagEmoji != null) ...[
                    const SizedBox(width: 24),
                    Text(_flagEmoji!, style: const TextStyle(fontSize: 48)),
                  ],
                ],
              ),
            ),
          ),

          // チーム名
          _sectionLabel('チーム名'),
          TextField(
            controller: _nameCtrl,
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              filled: true,
              fillColor: const Color(0xFF1E293B),
              hintText: 'チーム名を入力',
              hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.4)),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 24),

          // 国旗・アイコン
          _sectionLabel('国旗・アイコン'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              // なし
              GestureDetector(
                onTap: () => setState(() => _flagEmoji = null),
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: const Color(0xFF1E293B),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: _flagEmoji == null ? Colors.white70 : Colors.white24,
                      width: _flagEmoji == null ? 2 : 1,
                    ),
                  ),
                  alignment: Alignment.center,
                  child: Text('なし',
                      style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.5), fontSize: 11)),
                ),
              ),
              ..._flagPresets.map((entry) {
                final (emoji, _) = entry;
                final selected = _flagEmoji == emoji;
                return GestureDetector(
                  onTap: () => setState(() => _flagEmoji = emoji),
                  child: Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: const Color(0xFF1E293B),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: selected ? Colors.white70 : Colors.white24,
                        width: selected ? 2 : 1,
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Text(emoji, style: const TextStyle(fontSize: 24)),
                  ),
                );
              }),
            ],
          ),
          const SizedBox(height: 24),

          // パターン
          _sectionLabel('ユニフォームパターン'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: JerseyPattern.values.map((p) {
              final selected = p == _pattern;
              return ChoiceChip(
                label: Text(_patternName(p)),
                selected: selected,
                onSelected: (_) => setState(() => _pattern = p),
              );
            }).toList(),
          ),
          const SizedBox(height: 24),

          // カラーピッカー
          _sectionLabel('カラー'),
          _colorPicker('メインカラー', _primaryHex, _primaryCtrl, (v) { setState(() => _primaryHex = v); }),
          _colorPicker('サブカラー', _secondaryHex, _secondaryCtrl, (v) { setState(() => _secondaryHex = v); }),
          _colorPicker('パンツ', _pantsHex, _pantsCtrl, (v) { setState(() => _pantsHex = v); }),

          if (_isEditing) ...[
            const SizedBox(height: 32),
            TextButton(
              onPressed: _delete,
              child: const Text('チームを削除', style: TextStyle(color: Colors.red)),
            ),
          ],
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  String _patternName(JerseyPattern p) => switch (p) {
        JerseyPattern.solid => '単色',
        JerseyPattern.stripes => '縦縞',
        JerseyPattern.border => '横縞',
        JerseyPattern.halves => '左右',
        JerseyPattern.quarters => '市松',
        JerseyPattern.diagonal => '斜め',
      };

  Widget _sectionLabel(String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(label,
          style: TextStyle(color: Colors.white.withValues(alpha: 0.6), fontSize: 13)),
    );
  }

  Widget _colorPicker(String label, String hex, TextEditingController ctrl, ValueChanged<String> onChanged) {
    final current = hexToColor(hex);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 12, bottom: 8),
          child: Row(
            children: [
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: current,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white24),
                ),
              ),
              const SizedBox(width: 10),
              Text(label, style: const TextStyle(color: Colors.white70, fontSize: 14)),
            ],
          ),
        ),
        SizedBox(
          height: 36,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: jerseyColorPresets.length,
            separatorBuilder: (_, __) => const SizedBox(width: 6),
            itemBuilder: (_, i) {
              final (presetHex, _) = jerseyColorPresets[i];
              final selected = presetHex.toUpperCase() == hex.toUpperCase();
              return GestureDetector(
                onTap: () {
                  ctrl.text = presetHex;
                  onChanged(presetHex);
                },
                child: Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: hexToColor(presetHex),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: selected ? Colors.white : Colors.white24,
                      width: selected ? 2.5 : 1,
                    ),
                  ),
                  child: selected
                      ? const Icon(Icons.check, size: 14, color: Colors.white)
                      : null,
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: ctrl,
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
      ],
    );
  }
}
