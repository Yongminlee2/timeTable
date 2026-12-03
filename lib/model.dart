import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:home_widget/home_widget.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'widget_card.dart';
import 'widget_week.dart';

/// 아이콘 그림 한 개 (assets/icons)
Widget ico(String key, double size) =>
    Image.asset('assets/icons/$key.png', width: size, height: size);

String dkey(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
DateTime dday(DateTime d) => DateTime(d.year, d.month, d.day);
String hhmm(int m) =>
    '${(m ~/ 60).toString().padLeft(2, '0')}:${(m % 60).toString().padLeft(2, '0')}';
const dayNames = ['월', '화', '수', '목', '금', '토', '일'];

class Kind {
  final String name, icon; // icon = assets/icons/<icon>.png
  final Color color;
  const Kind(this.name, this.icon, this.color);
}

const kinds = [
  Kind('학교', 'school', Color(0xFF4D8DFF)),
  Kind('학원', 'books', Color(0xFF8B5CF6)),
  Kind('운동', 'soccer', Color(0xFF22C58B)),
  Kind('식사', 'rice', Color(0xFFFF9F43)),
  Kind('놀이', 'game', Color(0xFFFF5C93)),
  Kind('기타', 'star', Color(0xFF8A94A6)),
];

/// 일정 하나. days 가 비면 date 하루짜리, 아니면 from 날짜부터 매주 days 요일 반복.
class Ev {
  String id, title;
  int kind, start, end; // start/end = 하루 중 분
  String date; // 하루짜리 날짜 or 반복 시작일 (yyyy-MM-dd)
  List<int> days; // 1=월 … 7=일
  List<String> skips; // 반복에서 빠지는 날
  String until; // 반복이 끝나는 날 (포함, '' 이면 계속)
  String icon; // '' 이면 종류 이모지, 아니면 assets/games/<icon>.png

  Ev({
    required this.id,
    required this.title,
    required this.kind,
    required this.start,
    required this.end,
    required this.date,
    this.days = const [],
    this.skips = const [],
    this.until = '',
    this.icon = '',
  });

  bool get repeats => days.isNotEmpty;

  bool occursOn(DateTime d) {
    final k = dkey(d);
    if (!repeats) return date == k;
    return days.contains(d.weekday) && k.compareTo(date) >= 0 && (until.isEmpty || k.compareTo(until) <= 0) && !skips.contains(k);
  }

  Map<String, dynamic> toJson() => {
        'id': id, 'title': title, 'kind': kind, 'start': start, 'end': end,
        'date': date, 'days': days, 'skips': skips, 'until': until, 'icon': icon,
      };

  factory Ev.fromJson(Map<String, dynamic> j) => Ev(
        id: j['id'], title: j['title'], kind: j['kind'], start: j['start'],
        end: j['end'], date: j['date'],
        days: List<int>.from(j['days']), skips: List<String>.from(j['skips']),
        until: j['until'] ?? '',
        icon: j['icon'] ?? '',
      );
}

class Store extends ChangeNotifier {
  final List<Ev> events = [];
  SharedPreferences? _p;
  int avatar = 0;
  int? viewStart, viewEnd; // 시간표에 보이는 시간 (시, 끝은 포함 안 함). null 이면 일정에 맞춰 자동
  List<int> wdays = [0, 1, 2, 3, 4, 5, 6]; // 주간 화면·위젯에 보일 요일 (0=월 … 6=일)
  static const avatarCount = 11;

  Future<void> load() async {
    _p = await SharedPreferences.getInstance();
    avatar = _p!.getInt('avatar') ?? 0;
    viewStart = _p!.getInt('vs');
    viewEnd = _p!.getInt('ve');
    final wd = _p!.getStringList('wd');
    if (wd != null && wd.isNotEmpty) wdays = wd.map(int.parse).toList()..sort();
    final s = _p!.getString('events');
    if (s != null) {
      events.addAll((jsonDecode(s) as List).map((e) => Ev.fromJson(e)));
    }
    pushWidget();
  }

  void setAvatar(int i) {
    avatar = i;
    _p?.setInt('avatar', i);
    notifyListeners();
    pushWidget();
  }

  void setView(int? s, int? e) {
    viewStart = s;
    viewEnd = e;
    if (s == null || e == null) {
      viewStart = viewEnd = null;
      _p?.remove('vs');
      _p?.remove('ve');
    } else {
      _p?.setInt('vs', s);
      _p?.setInt('ve', e);
    }
    notifyListeners();
    pushWidget();
  }

  void setWdays(List<int> d) {
    if (d.isEmpty) return; // 최소 하루는 보이게
    wdays = d.toList()..sort();
    _p?.setStringList('wd', wdays.map((e) => '$e').toList());
    notifyListeners();
    pushWidget();
  }

  List<Ev> on(DateTime d) =>
      events.where((e) => e.occursOn(d)).toList()..sort((a, b) => a.start - b.start);

  void _changed() {
    _p?.setString('events', jsonEncode(events.map((e) => e.toJson()).toList()));
    notifyListeners();
    pushWidget();
  }

  void save(Ev e) {
    events.removeWhere((x) => x.id == e.id);
    events.add(e);
    _changed();
  }

  /// 반복 일정에서 [d] 하루만 빼기 (하루짜리면 통째로 삭제).
  void removeOne(Ev e, DateTime d) {
    if (!e.repeats) {
      events.removeWhere((x) => x.id == e.id);
    } else {
      e.skips = [...e.skips, dkey(d)];
    }
    _changed();
  }

  /// 반복 일정을 [d] 전날로 끝낸다 (지난 일정은 남김). 시작 전이면 통째로 삭제.
  void endBefore(Ev e, DateTime d) {
    if (dkey(d).compareTo(e.date) <= 0) {
      events.removeWhere((x) => x.id == e.id);
    } else {
      e.until = dkey(d.subtract(const Duration(days: 1)));
    }
    _changed();
  }

  void remove(Ev e) {
    events.removeWhere((x) => x.id == e.id);
    _changed();
  }

  /// 홈화면 위젯에 오늘 일정과 캐릭터 상태를 넘긴다.
  Future<void> pushWidget() async {
    try {
      final now = DateTime.now();
      final list = on(now);
      await HomeWidget.saveWidgetData('stamp', DateTime.now().millisecondsSinceEpoch.toString());
      await renderCard(now, list, avatar);
      await renderWeek(now, on, avatar, viewStart, viewEnd, wdays);
      await HomeWidget.updateWidget(qualifiedAndroidName: 'com.peep.timetable.TimetableWidget');
      await HomeWidget.updateWidget(qualifiedAndroidName: 'com.peep.timetable.TimetableWeekWidget');
    } catch (_) {} // 위젯 없는 환경(테스트 등)에서는 무시
  }
}

enum Face { sleep, study, sport, eat, play, rush, free, done }

class Mood {
  final Face face;
  final String icon, msg; // icon = assets/icons/<icon>.png
  const Mood(this.face, this.icon, this.msg);
}

/// 병아리 그림 (assets/chick) — 상태별 포즈
String chickOf(Mood m) {
  final n = switch (m.face) {
    Face.sleep => 'sleep',
    Face.study => m.icon == 'pencil' ? 'write' : 'book',
    Face.sport => 'cheer',
    Face.eat => 'clap',
    Face.play => 'listen',
    Face.rush => 'think',
    Face.free => 'idle',
    Face.done => 'cheerup',
  };
  return 'assets/chick/chick_$n.png';
}

/// 지금 시각과 오늘 일정으로 캐릭터 상태를 고른다.
Mood moodAt(DateTime now, List<Ev> today) {
  final t = now.hour * 60 + now.minute;
  if (t < 6 * 60 || t >= 22 * 60) return const Mood(Face.sleep, 'sleep', '쿨쿨… 잘 자요');
  for (final e in today) {
    if (t >= e.start && t < e.end) {
      final left = e.end - t;
      switch (e.kind) {
        case 0:
          return Mood(Face.study, 'book', '${e.title} 중! $left분 남았어요');
        case 1:
          return Mood(Face.study, 'pencil', '${e.title} 열공 중! $left분 남았어요');
        case 2:
          return Mood(Face.sport, 'muscle', '${e.title} 신난다! $left분 남았어요');
        case 3:
          return Mood(Face.eat, 'yum', '냠냠 ${e.title} 시간');
        case 4:
          return Mood(Face.play, 'starstruck', '${e.title} 시간이다!');
        default:
          return Mood(Face.free, 'smile', '${e.title} 하는 중 ($left분 남음)');
      }
    }
  }
  final next = today.where((e) => e.start > t).toList();
  if (next.isNotEmpty) {
    final n = next.first, d = n.start - t;
    if (d <= 30) return Mood(Face.rush, 'flushed', '${n.title}까지 $d분! 서두르자');
    return Mood(Face.free, 'cool', '다음은 ${hhmm(n.start)} ${n.title}');
  }
  if (t < 12 * 60) return const Mood(Face.free, 'sun', '좋은 아침! 오늘도 힘내요');
  return const Mood(Face.done, 'party', '오늘 일정 끝! 푹 쉬어요');
}
