// 시대·사건·인물·장소 자료 (assets/data/)
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;

// ---------------------------------------------------------------- 글자 만들기

/// -930 → '기원전 930년', 30 → '기원후 30년'
String yearName(int y) => y < 0 ? '기원전 ${-y}년' : '기원후 $y년';

/// 같은 기원 안이면 '기원전 930–909년', 기원이 바뀌면 '기원전 6년 ~ 기원후 4년'
String yearText(int start, int? end, {bool approx = false}) {
  String range;
  if (end == null || end == start) {
    range = yearName(start);
  } else if ((start < 0) == (end < 0)) {
    final String era = start < 0 ? '기원전' : '기원후';
    range = '$era ${start.abs()}–${end.abs()}년';
  } else {
    range = '${yearName(start)} ~ ${yearName(end)}';
  }
  return approx ? '약 $range' : range;
}

/// {'book':'창세기','from':'1:1','to':'2:3'} → '창세기 1:1-2:3'
String refText(dynamic r) {
  final String book = r['book'] as String;
  final String from = r['from'] as String;
  final String to = r['to'] as String;
  if (from == to) return '$book $from';
  final List<String> a = from.split(':');
  final List<String> b = to.split(':');
  if (a.length == 2 && b.length == 2 && a[0] == b[0]) {
    return '$book $from-${b[1]}'; // 같은 장: 3:13-17
  }
  return '$book $from-$to';
}

Color hexColor(String hex) =>
    Color(int.parse(hex.replaceFirst('#', ''), radix: 16) | 0xFF000000);

// ---------------------------------------------------------------- 자료

class Era {
  Era.fromJson(Map<String, dynamic> j)
    : id = j['id'] as String,
      order = j['order'] as int,
      name = j['name'] as String,
      color = hexColor(j['color'] as String),
      period = j['period'] as String,
      summary = j['summary'] as String,
      books = List<String>.from(j['books'] as List<dynamic>),
      keyPeople = List<String>.from(j['keyPeople'] as List<dynamic>);

  final String id;
  final int order;
  final String name;
  final Color color;
  final String period;
  final String summary;
  final List<String> books;
  final List<String> keyPeople; // 인물 id (people.json)

  /// events_01_primeval.json 처럼 순서 두 자리 + id
  String get file =>
      'assets/data/events_${order.toString().padLeft(2, '0')}_$id.json';
}

/// 모든 시대에 공통인 사건 (분열왕국의 level·kingdom 같은 칸은 쓰지 않습니다)
class StoryEvent {
  StoryEvent.fromJson(Map<String, dynamic> j)
    : id = j['id'] as String,
      order = j['order'] as int,
      title = j['title'] as String,
      summary = j['summary'] as String,
      detail = j['detail'] as String?,
      hasBiblical = j['hasBiblical'] != false,
      dateText = _dateText(j['date'] as Map<String, dynamic>?),
      year = (j['date'] as Map<String, dynamic>?)?['default'] as int?,
      refs = <String>[
        for (final dynamic r in j['refs'] as List<dynamic>) refText(r),
      ],
      place = _place(j),
      relatedRefs = <String>[
        for (final dynamic r
            in (j['relatedRefs'] as List<dynamic>?) ?? <dynamic>[])
          refText(r),
      ],
      people = List<String>.from(j['people'] as List<dynamic>),
      places = List<String>.from(j['places'] as List<dynamic>);

  final String id;
  final int order;
  final String title;
  final String summary;
  final String? detail; // 자세한 설명 (없으면 null)
  final bool hasBiblical; // false = 성경 밖의 역사 (중간기)
  final String? dateText; // 연도를 모르면 null
  final int? year; // 대표 연도 (기원전은 음수, 모르면 null)
  final List<String> refs;
  final List<String> relatedRefs;
  final List<String> people;
  final List<String> places;

  /// 연대표 눈금에 적을 위치: '창세기 12장', 본문이 없으면 연도
  final String? place;

  static String? _place(Map<String, dynamic> j) {
    final List<dynamic> refs = j['refs'] as List<dynamic>;
    if (refs.isNotEmpty) {
      final String chapter = (refs.first['from'] as String).split(':').first;
      return '${refs.first['book']} $chapter장';
    }
    final Map<String, dynamic>? d = j['date'] as Map<String, dynamic>?;
    final int? y = (d?['default'] ?? d?['early']) as int?;
    return y == null ? null : yearName(y);
  }

  static String? _dateText(Map<String, dynamic>? d) {
    if (d == null) return null;
    if (d['default'] != null) {
      return yearText(
        d['default'] as int,
        d['end'] as int?,
        approx: d['approx'] == true,
      );
    }
    if (d['early'] != null && d['late'] != null) {
      // 학설에 따라 연대가 다른 경우: 그 사이 어딘가
      final int a = d['early'] as int;
      final int b = d['late'] as int;
      if ((a < 0) == (b < 0)) {
        final String era = a < 0 ? '기원전' : '기원후';
        return '$era ${a.abs()}~${b.abs()}년 사이';
      }
      return '${yearName(a)} ~ ${yearName(b)} 사이';
    }
    return null;
  }
}

/// 통일왕국 왕처럼 시대 화면 위쪽에 보여 줄 통치자
class Ruler {
  Ruler.fromJson(Map<String, dynamic> j)
    : name = j['name'] as String,
      start = j['start'] as int,
      end = j['end'] as int,
      note = j['note'] as String?;

  final String name;
  final int start;
  final int end;
  final String? note;
}

class Catalog {
  Catalog(this.eras, this.events, this.people, this.places, this.rulers);

  final List<Era> eras;
  final Map<String, List<StoryEvent>> events; // 시대 id → 사건 (순서대로)
  final Map<String, String> people; // 인물 id → 이름
  final Map<String, String> places; // 장소 id → 이름
  final Map<String, List<Ruler>> rulers; // 시대 id → 왕

  String personName(String id) => people[id] ?? id;
  String placeName(String id) => places[id] ?? id;

  static Future<List<dynamic>> _list(String path) async =>
      jsonDecode(await rootBundle.loadString(path)) as List<dynamic>;

  static Future<Catalog> load() async {
    final List<Era> eras = <Era>[
      for (final dynamic e in await _list('assets/data/eras.json'))
        Era.fromJson(e as Map<String, dynamic>),
    ]..sort((Era a, Era b) => a.order.compareTo(b.order));

    final Map<String, List<StoryEvent>> events = <String, List<StoryEvent>>{};
    for (final Era era in eras) {
      events[era.id] = <StoryEvent>[
        for (final dynamic e in await _list(era.file))
          StoryEvent.fromJson(e as Map<String, dynamic>),
      ]..sort((StoryEvent a, StoryEvent b) => a.order.compareTo(b.order));
    }

    Map<String, String> names(List<dynamic> list) => <String, String>{
      for (final dynamic p in list) p['id'] as String: p['name'] as String,
    };

    final Map<String, dynamic> kings =
        jsonDecode(await rootBundle.loadString('assets/data/kings.json'))
            as Map<String, dynamic>;
    final List<Ruler> united = <Ruler>[
      for (final dynamic k in kings['kings'] as List<dynamic>)
        if (k['kingdom'] == 'united') Ruler.fromJson(k as Map<String, dynamic>),
    ]..sort((Ruler a, Ruler b) => a.start.compareTo(b.start));

    return Catalog(
      eras,
      events,
      names(await _list('assets/data/people.json')),
      names(await _list('assets/data/places.json')),
      <String, List<Ruler>>{'united_kingdom': united},
    );
  }
}
