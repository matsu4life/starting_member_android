import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/team.dart';
import '../models/player.dart';
import '../models/staff.dart';
import '../models/lineup.dart';
import '../models/match_record.dart';
import 'package:uuid/uuid.dart';

class AppStore extends ChangeNotifier {
  List<Team> _teams = [];
  Uint8List? _backgroundImageData;
  double backgroundOpacity = 0.3;
  double backgroundScale = 1.0;

  String? _docsPath;

  List<Team> get teams => _teams;
  Uint8List? get backgroundImageData => _backgroundImageData;

  AppStore() {
    _load();
  }

  // ── 永続化 ──────────────────────────────────────────────

  Future<File> get _teamsFile async {
    final dir = await getApplicationDocumentsDirectory();
    return File('${dir.path}/teams.json');
  }

  Future<File> get _bgFile async {
    final dir = await getApplicationDocumentsDirectory();
    return File('${dir.path}/background.jpg');
  }

  Future<void> _load() async {
    try {
      _docsPath = (await getApplicationDocumentsDirectory()).path;
      final file = await _teamsFile;
      if (await file.exists()) {
        final json = jsonDecode(await file.readAsString()) as List<dynamic>;
        _teams = json.map((e) => Team.fromJson(e as Map<String, dynamic>)).toList();
      }

      final bgFile = await _bgFile;
      if (await bgFile.exists()) {
        _backgroundImageData = await bgFile.readAsBytes();
      }

      final prefs = await SharedPreferences.getInstance();
      backgroundOpacity = prefs.getDouble('bgOpacity') ?? 0.3;
      backgroundScale = prefs.getDouble('bgScale') ?? 1.0;

      notifyListeners();
    } catch (_) {}
  }

  Future<void> _save() async {
    final file = await _teamsFile;
    final json = jsonEncode(_teams.map((t) => t.toJson()).toList());
    await file.writeAsString(json);
  }

  Future<void> saveBackgroundImage(Uint8List data) async {
    _backgroundImageData = data;
    final file = await _bgFile;
    await file.writeAsBytes(data);
    notifyListeners();
  }

  Future<void> removeBackgroundImage() async {
    _backgroundImageData = null;
    final file = await _bgFile;
    if (await file.exists()) await file.delete();
    notifyListeners();
  }

  Future<void> saveBackgroundSettings({double? opacity, double? scale}) async {
    if (opacity != null) backgroundOpacity = opacity;
    if (scale != null) backgroundScale = scale;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('bgOpacity', backgroundOpacity);
    await prefs.setDouble('bgScale', backgroundScale);
    notifyListeners();
  }

  // ── チーム CRUD ──────────────────────────────────────────

  Future<void> addTeam(Team team) async {
    _teams.add(team);
    notifyListeners();
    await _save();
  }

  Future<void> updateTeam(Team team) async {
    final idx = _teams.indexWhere((t) => t.id == team.id);
    if (idx != -1) {
      _teams[idx] = team;
      notifyListeners();
      await _save();
    }
  }

  Future<void> deleteTeam(String teamId) async {
    _teams.removeWhere((t) => t.id == teamId);
    notifyListeners();
    await _save();
  }

  Team? getTeam(String teamId) {
    try {
      return _teams.firstWhere((t) => t.id == teamId);
    } catch (_) {
      return null;
    }
  }

  // ── 選手 CRUD ────────────────────────────────────────────

  Future<void> addPlayer(String teamId, Player player) async {
    final team = getTeam(teamId);
    if (team == null) return;
    team.players.add(player);
    notifyListeners();
    await _save();
  }

  Future<void> updatePlayer(String teamId, Player player) async {
    final team = getTeam(teamId);
    if (team == null) return;
    final idx = team.players.indexWhere((p) => p.id == player.id);
    if (idx != -1) {
      team.players[idx] = player;
      notifyListeners();
      await _save();
    }
  }

  Future<void> deletePlayer(String teamId, String playerId) async {
    final team = getTeam(teamId);
    if (team == null) return;
    team.players.removeWhere((p) => p.id == playerId);
    notifyListeners();
    await _save();
  }

  // ── スタッフ CRUD ────────────────────────────────────────

  Future<void> addStaff(String teamId, StaffMember staff) async {
    final team = getTeam(teamId);
    if (team == null) return;
    team.staff.add(staff);
    notifyListeners();
    await _save();
  }

  Future<void> updateStaff(String teamId, StaffMember staff) async {
    final team = getTeam(teamId);
    if (team == null) return;
    final idx = team.staff.indexWhere((s) => s.id == staff.id);
    if (idx != -1) {
      team.staff[idx] = staff;
      notifyListeners();
      await _save();
    }
  }

  Future<void> deleteStaff(String teamId, String staffId) async {
    final team = getTeam(teamId);
    if (team == null) return;
    team.staff.removeWhere((s) => s.id == staffId);
    notifyListeners();
    await _save();
  }

  // ── スタメン履歴 ──────────────────────────────────────────

  Future<void> saveLineup(String teamId, Lineup lineup) async {
    final team = getTeam(teamId);
    if (team == null) return;
    final idx = team.lineupHistory.indexWhere((l) => l.id == lineup.id);
    if (idx != -1) {
      // スタメン編集画面は試合記録を扱わないので、既存の記録を引き継ぐ
      lineup.record ??= team.lineupHistory[idx].record;
      team.lineupHistory[idx] = lineup;
    } else {
      team.lineupHistory.insert(0, lineup);
    }
    notifyListeners();
    await _save();
  }

  Future<void> deleteLineup(String teamId, String lineupId) async {
    final team = getTeam(teamId);
    if (team == null) return;
    final target = team.lineupHistory.where((l) => l.id == lineupId);
    for (final l in target) {
      for (final f in l.record?.photoFiles ?? const <String>[]) {
        await _deletePhotoFile(f);
      }
    }
    team.lineupHistory.removeWhere((l) => l.id == lineupId);
    notifyListeners();
    await _save();
  }

  // ── 試合記録 ──────────────────────────────────────────────

  /// 記録を変更したら呼ぶ（record は Lineup 内のオブジェクトを直接編集してOK）
  Future<void> saveMatchRecord(String teamId, String lineupId, MatchRecord record) async {
    final team = getTeam(teamId);
    if (team == null) return;
    final idx = team.lineupHistory.indexWhere((l) => l.id == lineupId);
    if (idx == -1) return;
    team.lineupHistory[idx].record = record;
    notifyListeners();
    await _save();
  }

  /// 試合写真は teams.json を膨らませないよう別ファイルで保存する
  Future<String> addMatchPhoto(Uint8List bytes) async {
    final dir = Directory('${(await getApplicationDocumentsDirectory()).path}/match_photos');
    if (!await dir.exists()) await dir.create(recursive: true);
    final name = '${const Uuid().v4()}.jpg';
    await File('${dir.path}/$name').writeAsBytes(bytes);
    return name;
  }

  File? matchPhotoFile(String name) {
    if (_docsPath == null) return null;
    return File('$_docsPath/match_photos/$name');
  }

  Future<void> deleteMatchPhoto(String name) => _deletePhotoFile(name);

  Future<void> _deletePhotoFile(String name) async {
    final f = matchPhotoFile(name);
    if (f != null && await f.exists()) await f.delete();
  }
}
