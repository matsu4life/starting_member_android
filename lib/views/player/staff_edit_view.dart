import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../models/staff.dart';
import '../../viewmodels/app_store.dart';
import '../shared/player_avatar.dart';

class StaffEditView extends StatefulWidget {
  final String teamId;
  final StaffMember? staff;
  const StaffEditView({super.key, required this.teamId, this.staff});

  @override
  State<StaffEditView> createState() => _StaffEditViewState();
}

class _StaffEditViewState extends State<StaffEditView> {
  late TextEditingController _nameCtrl;
  late TextEditingController _roleCtrl;
  late TextEditingController _noteCtrl;
  late StaffMember _working;

  bool get _isEditing => widget.staff != null;

  static const _roles = ['監督', 'コーチ', 'GKコーチ', 'フィジカルコーチ', 'マネージャー', 'トレーナー'];

  @override
  void initState() {
    super.initState();
    _working = widget.staff != null
        ? StaffMember(
            id: widget.staff!.id,
            name: widget.staff!.name,
            role: widget.staff!.role,
            photoData: widget.staff!.photoData,
            originalPhotoData: widget.staff!.originalPhotoData,
            note: widget.staff!.note,
          )
        : StaffMember(name: '');
    _nameCtrl = TextEditingController(text: _working.name);
    _roleCtrl = TextEditingController(text: _working.role);
    _noteCtrl = TextEditingController(text: _working.note);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _roleCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto(ImageSource source) async {
    final picker = ImagePicker();
    final xfile = await picker.pickImage(source: source, imageQuality: 85);
    if (xfile == null) return;
    final bytes = await xfile.readAsBytes();
    setState(() {
      _working.photoData = bytes;
      _working.originalPhotoData = bytes;
    });
  }

  Future<void> _save() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('スタッフ名を入力してください')),
      );
      return;
    }

    _working.name = name;
    _working.role = _roleCtrl.text.trim().isEmpty ? '監督' : _roleCtrl.text.trim();
    _working.note = _noteCtrl.text.trim();

    final store = context.read<AppStore>();
    if (_isEditing) {
      await store.updateStaff(widget.teamId, _working);
    } else {
      await store.addStaff(widget.teamId, _working);
    }
    if (mounted) Navigator.pop(context);
  }

  Future<void> _delete() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('スタッフを削除'),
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
      await context.read<AppStore>().deleteStaff(widget.teamId, _working.id);
      if (mounted) Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'スタッフ編集' : 'スタッフ追加'),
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
          Center(
            child: GestureDetector(
              onTap: _showPhotoOptions,
              child: Stack(
                children: [
                  StaffAvatar(staff: _working, size: 80),
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: const BoxDecoration(
                        color: Color(0xFF64748B),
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
          _label('名前'),
          TextField(
            controller: _nameCtrl,
            style: const TextStyle(color: Colors.white),
            decoration: _inputDeco('例：田中 監督'),
          ),
          const SizedBox(height: 16),
          _label('役割'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _roles.map((r) {
              final selected = _roleCtrl.text == r;
              return ChoiceChip(
                label: Text(r),
                selected: selected,
                onSelected: (_) => setState(() => _roleCtrl.text = r),
                selectedColor: const Color(0xFF64748B),
                labelStyle: TextStyle(
                  color: selected ? Colors.white : Colors.white70,
                ),
                backgroundColor: const Color(0xFF1E293B),
              );
            }).toList(),
          ),
          const SizedBox(height: 16),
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
              child: const Text('スタッフを削除', style: TextStyle(color: Colors.red)),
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
                    _working.photoData = null;
                    _working.originalPhotoData = null;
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
