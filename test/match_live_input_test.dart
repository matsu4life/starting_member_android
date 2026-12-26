import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:starting_member/models/formation_presets.dart';
import 'package:starting_member/models/lineup.dart';
import 'package:starting_member/models/match_record.dart';
import 'package:starting_member/models/player.dart';
import 'package:starting_member/models/team.dart';
import 'package:starting_member/viewmodels/app_store.dart';
import 'package:starting_member/views/match/match_detail_view.dart';
import 'package:starting_member/views/match/match_live_input_view.dart';
import 'package:starting_member/views/match/season_stats_view.dart';

class _FakePathProvider extends PathProviderPlatform with MockPlatformInterfaceMixin {
  final String dir;
  _FakePathProvider(this.dir);
  @override
  Future<String?> getApplicationDocumentsPath() async => dir;
}

void main() {
  late Directory tmp;
  late AppStore store;
  late Team team;
  late Lineup lineup;

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('sm_test');
    PathProviderPlatform.instance = _FakePathProvider(tmp.path);
    SharedPreferences.setMockInitialValues({});

    store = AppStore();
    await Future<void>.delayed(const Duration(milliseconds: 50));

    final formation = FormationPresets.forFormat(GameFormat.eleven).first;
    team = Team(
      name: 'テストFC',
      players: [for (var i = 1; i <= 14; i++) Player(id: 'p$i', name: '選手$i', number: i)],
    );
    lineup = Lineup(
      opponentName: '相手FC',
      formation: formation,
      date: DateTime(2026, 5, 10),
      assignments: [
        for (var i = 0; i < 11; i++)
          PositionAssignment(slotId: formation.slots[i].id, playerId: 'p${i + 1}'),
      ],
      benchPlayerIds: ['p12', 'p13', 'p14'],
    );
    team.lineupHistory.add(lineup);
    await store.addTeam(team);
  });

  tearDown(() async {
    await tmp.delete(recursive: true);
  });

  Future<void> pumpLive(WidgetTester tester) async {
    await tester.pumpWidget(
      ChangeNotifierProvider<AppStore>.value(
        value: store,
        child: MaterialApp(
          theme: ThemeData.dark(useMaterial3: true),
          home: MatchLiveInputView(teamId: team.id, lineupId: lineup.id),
        ),
      ),
    );
    await tester.pump();
  }

  MatchRecord rec() => store.getTeam(team.id)!.lineupHistory.first.record!;

  testWidgets('得点→アシストの2タップ選択でスコアとアシストが記録される', (tester) async {
    await tester.binding.setSurfaceSize(const Size(420, 900));
    await pumpLive(tester);

    expect(find.text('0 - 0'), findsOneWidget);

    await tester.tap(find.text('得点'));
    await tester.pumpAndSettle();
    expect(find.text('得点したのは？'), findsOneWidget);
    await tester.tap(find.text('9')); // 背番号9
    await tester.pumpAndSettle();
    expect(find.text('アシストは？'), findsOneWidget);
    await tester.tap(find.text('10'));
    await tester.pumpAndSettle();

    expect(find.text('1 - 0'), findsOneWidget);
    expect(rec().events.single.playerId, 'p9');
    expect(rec().events.single.assistPlayerId, 'p10');
    // 経過に表示される
    expect(find.textContaining('#9 選手9'), findsOneWidget);
    expect(find.textContaining('A: #10 選手10'), findsOneWidget);
  });

  testWidgets('アシストなしを選べる／アシスト選択を閉じても得点は残る', (tester) async {
    await tester.binding.setSurfaceSize(const Size(420, 900));
    await pumpLive(tester);

    await tester.tap(find.text('得点'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('9'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('アシストなし'));
    await tester.pumpAndSettle();
    expect(rec().events.last.assistPlayerId, isNull);

    // 2点目：アシストのシートを外側タップで閉じる
    await tester.tap(find.text('得点'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('7'));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(200, 20));
    await tester.pumpAndSettle();
    expect(rec().scoreFor, 2);
  });

  testWidgets('交代：ピッチ上→ベンチの順に選び、交代後はIN選手が候補に出る', (tester) async {
    await tester.binding.setSurfaceSize(const Size(420, 900));
    await pumpLive(tester);

    await tester.tap(find.text('交代'));
    await tester.pumpAndSettle();
    expect(find.text('OUT（下がる選手）'), findsOneWidget);
    // ベンチの12番はまだ出ていない
    expect(find.text('12'), findsNothing);
    await tester.tap(find.text('4'));
    await tester.pumpAndSettle();
    expect(find.text('IN（入る選手）'), findsOneWidget);
    await tester.tap(find.text('12'));
    await tester.pumpAndSettle();

    final e = rec().events.single;
    expect(e.type, MatchEventType.sub);
    expect(e.playerOutId, 'p4');
    expect(e.playerInId, 'p12');

    // 次の得点者候補：12番はピッチ上、下がった4番は「ベンチ・その他」側に回る
    await tester.tap(find.text('得点'));
    await tester.pumpAndSettle();
    expect(find.text('12'), findsOneWidget);
    expect(find.text('ベンチ・その他'), findsOneWidget);
    final y12 = tester.getTopLeft(find.text('12')).dy;
    final y4 = tester.getTopLeft(find.text('4')).dy;
    final yHeader = tester.getTopLeft(find.text('ベンチ・その他')).dy;
    expect(y12 < yHeader, isTrue);
    expect(y4 > yHeader, isTrue);
  });

  testWidgets('警告・失点・取り消し', (tester) async {
    await tester.binding.setSurfaceSize(const Size(420, 900));
    await pumpLive(tester);

    await tester.tap(find.text('警告'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('5'));
    await tester.pumpAndSettle();
    expect(rec().events.single.type, MatchEventType.yellow);

    await tester.tap(find.text('失点'));
    await tester.pump(); // スナックバーを構築
    await tester.pump(const Duration(milliseconds: 400)); // 滑り込み完了
    expect(find.text('0 - 1'), findsOneWidget);

    await tester.tap(find.text('取り消す'));
    await tester.pumpAndSettle();
    expect(find.text('0 - 0'), findsOneWidget);
    // 取り消されたのは直前の失点で、その前の警告は残る
    expect(rec().events.map((e) => e.type), [MatchEventType.yellow]);
  });

  testWidgets('スタッツタブでカウントを増減できる', (tester) async {
    await tester.binding.setSurfaceSize(const Size(420, 900));
    await pumpLive(tester);

    await tester.tap(find.text('スタッツ'));
    await tester.pumpAndSettle();
    // 先頭（シュート）の自チーム側 ＋
    await tester.tap(find.byIcon(Icons.add_circle).first);
    await tester.tap(find.byIcon(Icons.add_circle).first);
    await tester.pumpAndSettle();
    expect(rec().stat(StatType.shots, mine: true), 2);
  });

  testWidgets('時計を開始するとイベントに分が入る（分不明にならない）', (tester) async {
    await tester.binding.setSurfaceSize(const Size(420, 900));
    await pumpLive(tester);

    // 時計が動いている間は毎フレーム再描画されるので pumpAndSettle は使わない
    await tester.tap(find.text('開始'));
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.text('失点'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(rec().events.single.minute, 1); // 0:00〜0:59 は1分
    await tester.tap(find.text('停止')); // タイマーを止めてテストを終える
    await tester.pump();
  });

  testWidgets('試合詳細・シーズン成績が記録を表示する', (tester) async {
    await tester.binding.setSurfaceSize(const Size(420, 1200));
    lineup.record = MatchRecord(events: [
      MatchEvent(type: MatchEventType.goal, minute: 12, playerId: 'p9', assistPlayerId: 'p10'),
      MatchEvent(type: MatchEventType.sub, minute: 60, playerOutId: 'p4', playerInId: 'p12'),
    ])
      ..comment = '良い試合'
      ..setStat(StatType.shots, mine: true, value: 9);
    await tester.runAsync(() => store.saveMatchRecord(team.id, lineup.id, lineup.record!));

    await tester.pumpWidget(
      ChangeNotifierProvider<AppStore>.value(
        value: store,
        child: MaterialApp(
          theme: ThemeData.dark(useMaterial3: true),
          home: MatchDetailView(teamId: team.id, lineupId: lineup.id),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('1 - 0'), findsOneWidget);
    expect(find.text('勝ち'), findsOneWidget);
    expect(find.text('良い試合'), findsOneWidget);
    expect(find.textContaining('OUT #4'), findsWidgets);

    await tester.pumpWidget(
      ChangeNotifierProvider<AppStore>.value(
        value: store,
        child: MaterialApp(
          theme: ThemeData.dark(useMaterial3: true),
          home: SeasonStatsView(teamId: team.id),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('2026年度'), findsWidgets);
    expect(find.text('選手9'), findsWidgets);
  });

  testWidgets('スタメンを再保存しても試合記録は消えない', (tester) async {
    lineup.record = MatchRecord(events: [
      MatchEvent(type: MatchEventType.goal, minute: 1, playerId: 'p9'),
    ]);
    await tester.runAsync(() => store.saveMatchRecord(team.id, lineup.id, lineup.record!));

    // スタメン編集画面が行うのと同じ：record を持たない新しい Lineup で保存
    final reEdited = Lineup(
      id: lineup.id,
      opponentName: '相手FC(修正)',
      formation: lineup.formation,
      date: lineup.date,
    );
    await tester.runAsync(() => store.saveLineup(team.id, reEdited));

    final saved = store.getTeam(team.id)!.lineupHistory.first;
    expect(saved.opponentName, '相手FC(修正)');
    expect(saved.record!.scoreFor, 1);
  });
}
