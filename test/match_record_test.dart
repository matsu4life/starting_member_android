import 'package:flutter_test/flutter_test.dart';
import 'package:starting_member/models/formation_presets.dart';
import 'package:starting_member/models/lineup.dart';
import 'package:starting_member/models/match_record.dart';
import 'package:starting_member/models/player.dart';
import 'package:starting_member/models/season_stats.dart';
import 'package:starting_member/models/team.dart';

Team _team() {
  final players = [
    for (var i = 1; i <= 14; i++) Player(id: 'p$i', name: '選手$i', number: i),
  ];
  return Team(name: 'テストFC', players: players);
}

Lineup _lineup({DateTime? date, MatchRecord? record, int starters = 11, int bench = 3}) {
  final formation = FormationPresets.forFormat(GameFormat.eleven).first;
  return Lineup(
    date: date ?? DateTime(2026, 5, 10),
    opponentName: '相手FC',
    formation: formation,
    assignments: [
      for (var i = 0; i < starters; i++)
        PositionAssignment(slotId: formation.slots[i].id, playerId: 'p${i + 1}'),
    ],
    benchPlayerIds: [for (var i = 0; i < bench; i++) 'p${starters + i + 1}'],
    record: record,
  );
}

void main() {
  group('スコア', () {
    test('得点・失点・オウンゴールからスコアを自動計算する', () {
      final r = MatchRecord(events: [
        MatchEvent(type: MatchEventType.goal, minute: 10, playerId: 'p9'),
        MatchEvent(type: MatchEventType.goal, minute: 50, playerId: 'p10', assistPlayerId: 'p9'),
        MatchEvent(type: MatchEventType.opponentGoal, minute: 30),
        MatchEvent(type: MatchEventType.ownGoal, minute: 70, playerId: 'p4'),
      ]);
      expect(r.scoreFor, 2);
      expect(r.scoreAgainst, 2);
      expect(r.result, 0);
    });

    test('直接入力したスコアがイベント集計より優先される', () {
      final r = MatchRecord(scoreForOverride: 3, scoreAgainstOverride: 1);
      expect(r.scoreFor, 3);
      expect(r.result, 1);
      expect(r.isPlayed, isTrue);
    });

    test('コメントや写真だけの記録は「試合結果あり」にならない', () {
      final r = MatchRecord(comment: 'よく走った', photoFiles: ['a.jpg']);
      expect(r.isPlayed, isFalse);
    });

    test('同じ分のイベントは入力順を保つ', () {
      final a = MatchEvent(id: 'a', type: MatchEventType.goal, minute: 20);
      final b = MatchEvent(id: 'b', type: MatchEventType.yellow, minute: 20);
      final c = MatchEvent(id: 'c', type: MatchEventType.goal, minute: 5);
      final r = MatchRecord(events: [a, b, c]);
      expect(r.sortedEvents.map((e) => e.id), ['c', 'a', 'b']);
    });
  });

  group('保存形式', () {
    test('試合記録つきの Lineup が JSON で往復できる', () {
      final lineup = _lineup(
        record: MatchRecord(
          kind: MatchKind.cup,
          venue: '麻生グラウンド',
          weather: '雨',
          comment: '勝った',
          photoFiles: ['x.jpg'],
          matchMinutes: 80,
          events: [
            MatchEvent(
                type: MatchEventType.sub, minute: 60, playerOutId: 'p4', playerInId: 'p12'),
            MatchEvent(
                type: MatchEventType.goal,
                minute: 65,
                playerId: 'p12',
                assistPlayerId: 'p9',
                note: 'PK'),
          ],
        )
          ..setStat(StatType.shots, mine: true, value: 12)
          ..setStat(StatType.corners, mine: false, value: 3),
      );
      final back = Lineup.fromJson(lineup.toJson());
      final r = back.record!;
      expect(r.kind, MatchKind.cup);
      expect(r.venue, '麻生グラウンド');
      expect(r.matchMinutes, 80);
      expect(r.photoFiles, ['x.jpg']);
      expect(r.events.length, 2);
      expect(r.events.last.assistPlayerId, 'p9');
      expect(r.events.last.note, 'PK');
      expect(r.stat(StatType.shots, mine: true), 12);
      expect(r.stat(StatType.corners, mine: false), 3);
    });

    test('試合記録がない従来のデータも読み込める', () {
      final json = _lineup().toJson()..remove('record');
      expect(Lineup.fromJson(json).record, isNull);
    });
  });

  group('出場・時間', () {
    test('交代と退場から出場時間を計算する', () {
      final lineup = _lineup(
        record: MatchRecord(matchMinutes: 90, events: [
          MatchEvent(type: MatchEventType.sub, minute: 60, playerOutId: 'p4', playerInId: 'p12'),
          MatchEvent(type: MatchEventType.red, minute: 80, playerId: 'p12'),
          MatchEvent(type: MatchEventType.yellow, minute: 30, playerId: 'p5'),
        ]),
      );
      final lines = playerLinesOf(lineup);
      expect(lines['p4']!.minutesPlayed(90), 60);
      expect(lines['p12']!.started, isFalse);
      expect(lines['p12']!.minutesPlayed(90), 20); // 60分IN → 80分退場
      expect(lines['p12']!.reds, 1);
      expect(lines['p5']!.minutesPlayed(90), 90);
      expect(lines['p5']!.yellows, 1);
      expect(lines.containsKey('p13'), isFalse); // 出なかったベンチは含まれない
    });

    test('現在ピッチにいる選手を交代・退場から求める', () {
      final lineup = _lineup();
      final events = [
        MatchEvent(type: MatchEventType.sub, minute: 60, playerOutId: 'p4', playerInId: 'p12'),
        MatchEvent(type: MatchEventType.red, minute: 70, playerId: 'p9'),
      ];
      final on = onFieldNow(lineup, events);
      expect(on.contains('p4'), isFalse);
      expect(on.contains('p12'), isTrue);
      expect(on.contains('p9'), isFalse);
      expect(on.length, 10);
    });
  });

  group('シーズン集計', () {
    Team build() {
      final team = _team();
      team.lineupHistory.addAll([
        _lineup(
          date: DateTime(2026, 5, 10),
          record: MatchRecord(events: [
            MatchEvent(type: MatchEventType.goal, minute: 10, playerId: 'p9', assistPlayerId: 'p10'),
            MatchEvent(type: MatchEventType.goal, minute: 50, playerId: 'p9'),
            MatchEvent(type: MatchEventType.opponentGoal, minute: 70),
          ]),
        ),
        _lineup(
          date: DateTime(2026, 6, 1),
          record: MatchRecord(kind: MatchKind.friendly, events: [
            MatchEvent(type: MatchEventType.opponentGoal, minute: 5),
            MatchEvent(type: MatchEventType.opponentGoal, minute: 25),
            MatchEvent(type: MatchEventType.goal, minute: 80, playerId: 'p10', assistPlayerId: 'p9'),
          ]),
        ),
        // 結果なし（コメントのみ）→ 集計に入らない
        _lineup(date: DateTime(2026, 6, 8), record: MatchRecord(comment: 'メモだけ')),
        // 翌年度（2027/04/01）
        _lineup(
          date: DateTime(2027, 4, 1),
          record: MatchRecord(events: [
            MatchEvent(type: MatchEventType.goal, minute: 1, playerId: 'p11'),
          ]),
        ),
      ]);
      return team;
    }

    test('年度ごとに通算成績と得点・アシストを集計する', () {
      final s = summarize(build(),
          season: 2026, startMonth: 4, kinds: {...MatchKind.values});
      expect(s.matches, 2);
      expect([s.wins, s.draws, s.losses], [1, 0, 1]);
      expect(s.goalsFor, 3);
      expect(s.goalsAgainst, 3);
      final p9 = s.players.firstWhere((p) => p.playerId == 'p9');
      expect(p9.goals, 2);
      expect(p9.assists, 1);
      expect(p9.appearances, 2);
      expect(p9.starts, 2);
      final p10 = s.players.firstWhere((p) => p.playerId == 'p10');
      expect(p10.goals, 1);
      expect(p10.assists, 1);
    });

    test('試合の区分で絞り込める', () {
      final s = summarize(build(),
          season: 2026, startMonth: 4, kinds: {MatchKind.league});
      expect(s.matches, 1);
      expect(s.goalsFor, 2);
    });

    test('年度の切り替わりは4/1、暦年なら1/1', () {
      expect(seasonOf(DateTime(2027, 3, 31), 4), 2026);
      expect(seasonOf(DateTime(2027, 4, 1), 4), 2027);
      expect(seasonOf(DateTime(2027, 3, 31), 1), 2027);
      expect(seasonsWithRecords(build(), 4), [2027, 2026]);
    });
  });
}
