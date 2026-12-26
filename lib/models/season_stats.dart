import 'lineup.dart';
import 'match_record.dart';
import 'team.dart';

/// 1試合での1選手の関与（出場・時間・得点など）
class PlayerMatchLine {
  final String playerId;
  bool started;
  int? minuteIn; // 途中出場の分（先発は null）
  int? minuteOut; // 交代・退場で下がった分
  int goals = 0;
  int assists = 0;
  int yellows = 0;
  int reds = 0;
  int ownGoals = 0;

  PlayerMatchLine(this.playerId, {this.started = false});

  int minutesPlayed(int matchMinutes) {
    final from = minuteIn ?? 0;
    final to = minuteOut ?? matchMinutes;
    final m = to - from;
    return m < 0 ? 0 : m;
  }
}

/// 試合記録から、選手ごとの関与を計算する（出場した選手だけ返す）
Map<String, PlayerMatchLine> playerLinesOf(Lineup lineup) {
  final record = lineup.record;
  final lines = <String, PlayerMatchLine>{};
  for (final a in lineup.assignments) {
    lines[a.playerId] = PlayerMatchLine(a.playerId, started: true);
  }
  if (record == null) return lines;

  PlayerMatchLine line(String id) =>
      lines.putIfAbsent(id, () => PlayerMatchLine(id));

  for (final e in record.sortedEvents) {
    switch (e.type) {
      case MatchEventType.goal:
        if (e.playerId != null) line(e.playerId!).goals++;
        if (e.assistPlayerId != null) line(e.assistPlayerId!).assists++;
      case MatchEventType.ownGoal:
        if (e.playerId != null) line(e.playerId!).ownGoals++;
      case MatchEventType.yellow:
        if (e.playerId != null) line(e.playerId!).yellows++;
      case MatchEventType.red:
        if (e.playerId != null) {
          final l = line(e.playerId!);
          l.reds++;
          l.minuteOut ??= e.minute;
        }
      case MatchEventType.sub:
        if (e.playerOutId != null) line(e.playerOutId!).minuteOut = e.minute;
        if (e.playerInId != null) line(e.playerInId!).minuteIn = e.minute;
      case MatchEventType.opponentGoal:
        break;
    }
  }
  return lines;
}

/// 現時点でピッチにいる選手ID（先発 − 交代で下がった/退場 ＋ 交代で入った）
Set<String> onFieldNow(Lineup lineup, List<MatchEvent> events) {
  final on = lineup.assignments.map((a) => a.playerId).toSet();
  for (final e in events) {
    if (e.type == MatchEventType.sub) {
      if (e.playerOutId != null) on.remove(e.playerOutId);
      if (e.playerInId != null) on.add(e.playerInId!);
    } else if (e.type == MatchEventType.red && e.playerId != null) {
      on.remove(e.playerId);
    }
  }
  return on;
}

/// 選手のシーズン通算
class PlayerSeasonStat {
  final String playerId;
  final String name;
  final int number;
  int appearances = 0;
  int starts = 0;
  int minutes = 0;
  int goals = 0;
  int assists = 0;
  int yellows = 0;
  int reds = 0;

  PlayerSeasonStat(this.playerId, this.name, this.number);
}

class SeasonSummary {
  int matches = 0;
  int wins = 0;
  int draws = 0;
  int losses = 0;
  int goalsFor = 0;
  int goalsAgainst = 0;
  final List<PlayerSeasonStat> players = [];

  int get goalDiff => goalsFor - goalsAgainst;
}

/// シーズンキー。startMonth=1 なら暦年、4 なら4月始まりの年度。
int seasonOf(DateTime date, int startMonth) =>
    date.month >= startMonth ? date.year : date.year - 1;

String seasonLabel(int season, int startMonth) =>
    startMonth == 1 ? '$season年' : '$season年度';

SeasonSummary summarize(
  Team team, {
  required int season,
  required int startMonth,
  required Set<MatchKind> kinds,
}) {
  final summary = SeasonSummary();
  final byId = <String, PlayerSeasonStat>{};
  final nameById = {for (final p in team.players) p.id: p};

  for (final lineup in team.lineupHistory) {
    final r = lineup.record;
    if (r == null || !r.isPlayed) continue;
    if (seasonOf(lineup.date, startMonth) != season) continue;
    if (!kinds.contains(r.kind)) continue;

    summary.matches++;
    summary.goalsFor += r.scoreFor;
    summary.goalsAgainst += r.scoreAgainst;
    final res = r.result;
    if (res > 0) {
      summary.wins++;
    } else if (res == 0) {
      summary.draws++;
    } else {
      summary.losses++;
    }

    for (final line in playerLinesOf(lineup).values) {
      final p = nameById[line.playerId];
      final stat = byId.putIfAbsent(
        line.playerId,
        () => PlayerSeasonStat(
          line.playerId,
          p?.name ?? '（削除済みの選手）',
          p?.number ?? 0,
        ),
      );
      stat.appearances++;
      if (line.started) stat.starts++;
      stat.minutes += line.minutesPlayed(r.matchMinutes);
      stat.goals += line.goals;
      stat.assists += line.assists;
      stat.yellows += line.yellows;
      stat.reds += line.reds;
    }
  }
  summary.players.addAll(byId.values);
  return summary;
}

/// 記録のある試合が存在するシーズン一覧（新しい順）
List<int> seasonsWithRecords(Team team, int startMonth) {
  final set = <int>{
    for (final l in team.lineupHistory)
      if (l.record?.isPlayed ?? false) seasonOf(l.date, startMonth),
  };
  return set.toList()..sort((a, b) => b.compareTo(a));
}
