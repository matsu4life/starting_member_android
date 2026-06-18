import 'package:flutter/material.dart';
import '../../models/lineup.dart';
import '../../models/formation_presets.dart';
import 'lineup_editor_view.dart';

class LineupSetupView extends StatefulWidget {
  final String teamId;
  final Lineup? existingLineup;
  const LineupSetupView({super.key, required this.teamId, this.existingLineup});

  @override
  State<LineupSetupView> createState() => _LineupSetupViewState();
}

class _LineupSetupViewState extends State<LineupSetupView> {
  GameFormat _format = GameFormat.eleven;
  Formation? _formation;
  late TextEditingController _opponentCtrl;
  DateTime _date = DateTime.now();
  PitchStyle _pitchStyle = PitchStyle.stripes;

  @override
  void initState() {
    super.initState();
    if (widget.existingLineup != null) {
      final l = widget.existingLineup!;
      _format = l.gameFormat;
      _formation = l.formation;
      _opponentCtrl = TextEditingController(text: l.opponentName);
      _date = l.date;
      _pitchStyle = l.pitchStyle;
    } else {
      _formation = FormationPresets.forFormat(_format).firstOrNull;
      _opponentCtrl = TextEditingController();
    }
  }

  @override
  void dispose() {
    _opponentCtrl.dispose();
    super.dispose();
  }

  void _proceed() {
    if (_formation == null) return;
    final opponent = _opponentCtrl.text.trim();
    final lineup = widget.existingLineup != null
        ? Lineup(
            id: widget.existingLineup!.id,
            date: _date,
            opponentName: opponent,
            gameFormat: _format,
            formation: _formation!,
            assignments: widget.existingLineup!.assignments,
            benchPlayerIds: widget.existingLineup!.benchPlayerIds,
            selectedStaffIds: widget.existingLineup!.selectedStaffIds,
            pitchStyle: _pitchStyle,
            note: widget.existingLineup!.note,
          )
        : Lineup(
            date: _date,
            opponentName: opponent,
            gameFormat: _format,
            formation: _formation!,
            pitchStyle: _pitchStyle,
          );

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => LineupEditorView(teamId: widget.teamId, lineup: lineup),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final presets = FormationPresets.forFormat(_format);

    return Scaffold(
      appBar: AppBar(title: const Text('スタメン設定')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _label('試合形式'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: GameFormat.values.map((f) {
              final sel = _format == f;
              return ChoiceChip(
                label: Text(f.label),
                selected: sel,
                onSelected: (_) => setState(() {
                  _format = f;
                  _formation = FormationPresets.forFormat(f).firstOrNull;
                }),
                selectedColor: const Color(0xFF2563EB),
                labelStyle: TextStyle(color: sel ? Colors.white : Colors.white70),
                backgroundColor: const Color(0xFF1E293B),
              );
            }).toList(),
          ),
          const SizedBox(height: 20),

          if (presets.isNotEmpty) ...[
            _label('フォーメーション'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: presets.map((f) {
                final sel = _formation?.id == f.id || _formation?.name == f.name;
                return ChoiceChip(
                  label: Text(f.name),
                  selected: sel,
                  onSelected: (_) => setState(() => _formation = f),
                  selectedColor: const Color(0xFF2563EB),
                  labelStyle: TextStyle(color: sel ? Colors.white : Colors.white70),
                  backgroundColor: const Color(0xFF1E293B),
                );
              }).toList(),
            ),
            const SizedBox(height: 20),
          ],

          _label('対戦相手（任意）'),
          TextField(
            controller: _opponentCtrl,
            style: const TextStyle(color: Colors.white),
            decoration: _inputDeco('例：○○FC'),
          ),
          const SizedBox(height: 20),

          _label('試合日'),
          ListTile(
            tileColor: const Color(0xFF1E293B),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            title: Text(
              '${_date.year}/${_date.month.toString().padLeft(2, '0')}/${_date.day.toString().padLeft(2, '0')}',
              style: const TextStyle(color: Colors.white),
            ),
            trailing: const Icon(Icons.calendar_today, color: Colors.white54),
            onTap: () async {
              final picked = await showDatePicker(
                context: context,
                initialDate: _date,
                firstDate: DateTime(2020),
                lastDate: DateTime(2030),
              );
              if (picked != null) setState(() => _date = picked);
            },
          ),
          const SizedBox(height: 20),

          _label('ピッチスタイル'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _pitchChip(PitchStyle.stripes, 'ストライプ'),
              _pitchChip(PitchStyle.checker, 'チェッカー'),
              _pitchChip(PitchStyle.diamond, 'ダイヤ'),
              _pitchChip(PitchStyle.plain, 'シンプル'),
            ],
          ),
          const SizedBox(height: 40),

          FilledButton(
            onPressed: _formation != null ? _proceed : null,
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(50),
            ),
            child: const Text('スタメン編集へ', style: TextStyle(fontSize: 16)),
          ),
        ],
      ),
    );
  }

  Widget _pitchChip(PitchStyle style, String label) {
    final sel = _pitchStyle == style;
    return ChoiceChip(
      label: Text(label),
      selected: sel,
      onSelected: (_) => setState(() => _pitchStyle = style),
      selectedColor: const Color(0xFF166534),
      labelStyle: TextStyle(color: sel ? Colors.white : Colors.white70),
      backgroundColor: const Color(0xFF1E293B),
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
