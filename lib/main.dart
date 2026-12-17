// 성경 연대기 앱 - 시작 화면, 하단 내비(홈/연대기/퀴즈/사용방법), 분열왕국 연대표
// 외부 패키지 없이 동작합니다. 데이터: assets/data/
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;

import 'bible_link.dart';
import 'catalog.dart';
import 'main_shell.dart';
import 'start_page.dart';

void main() => runApp(const MyApp());

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '성경 연대기',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: const Color(0xFF2F5D62)),
      home: const HomePage(),
    );
  }
}

// ---------------------------------------------------------------- 데이터

class BibleEvent {
  BibleEvent.fromJson(Map<String, dynamic> j)
    : id = j['id'] as String,
      title = j['title'] as String,
      kingdom = j['kingdom'] as String,
      level = j['level'] as int,
      summary = j['summary'] as String,
      detail = j['detail'] as String?,
      start = (j['date'] as Map<String, dynamic>)['default'] as int,
      end = (j['date'] as Map<String, dynamic>)['end'] as int?,
      approx = (j['date'] as Map<String, dynamic>)['approx'] == true,
      estimated = (j['date'] as Map<String, dynamic>)['basis'] == 'estimate',
      people = List<String>.from(j['people'] as List<dynamic>),
      refs = <String>[
        for (final dynamic r in j['refs'] as List<dynamic>) refText(r),
      ];

  final String id;
  final String title;
  final String kingdom;
  final int level;
  final String summary;
  final String? detail; // 자세한 설명 (없으면 null)
  final int start;
  final int? end;
  final bool approx;
  final bool estimated;
  final List<String> people;
  final List<String> refs;

  String get dateText =>
      yearText(start, end, approx: approx) + (estimated ? ' (추정)' : '');
}

/// 왕·선지자·제국 통치자를 모두 막대 하나로 다룹니다.
class Span {
  Span.fromJson(Map<String, dynamic> j, {this.prefix = ''})
    : id = j['id'] as String,
      name = j['name'] as String,
      start = j['start'] as int,
      end = j['end'] as int,
      soleStart = j['soleStart'] as int?,
      note = j['note'] as String?,
      approx = j['approx'] == true,
      kings = List<String>.from((j['kings'] as List<dynamic>?) ?? <dynamic>[]),
      prophets = List<String>.from(
        (j['prophets'] as List<dynamic>?) ?? <dynamic>[],
      ),
      refs = <String>[
        for (final dynamic r in (j['refs'] as List<dynamic>?) ?? <dynamic>[])
          refText(r),
      ];

  final String prefix;
  final String id;
  final String name;
  final int start;
  final int end;
  final int? soleStart;
  final String? note;
  final bool approx;
  final List<String> kings; // 선지자: 활동 당시의 왕
  final List<String> prophets; // 왕: 함께한 선지자 (kings.json)
  final List<String> refs; // 왕: 본문 (kings.json)

  String get label => prefix.isEmpty ? name : '$prefix $name';
}

class Lane {
  Lane(this.title, this.color, this.spans);
  final String title;
  final Color color;
  final List<Span> spans;
}

class BibleData {
  BibleData(this.events, this.lanes, this.people);
  final List<BibleEvent> events;
  final List<Lane> lanes;
  final Map<String, String> people; // 인물 id → 이름 (people.json)

  Span? find(String id) {
    for (final Lane lane in lanes) {
      for (final Span s in lane.spans) {
        if (s.id == id) return s;
      }
    }
    return null;
  }

  String nameOf(String id) => find(id)?.name ?? people[id] ?? id;

  static Future<BibleData> load(Map<String, String> people) async {
    final String a = await rootBundle.loadString(
      'assets/data/events_06_divided_kingdom.json',
    );
    final String b = await rootBundle.loadString('assets/data/reigns.json');
    final String c = await rootBundle.loadString('assets/data/kings.json');

    final List<BibleEvent> events = <BibleEvent>[
      for (final dynamic e in jsonDecode(a) as List<dynamic>)
        BibleEvent.fromJson(e as Map<String, dynamic>),
    ]..sort((BibleEvent x, BibleEvent y) => x.start.compareTo(y.start));

    final Map<String, dynamic> r = jsonDecode(b) as Map<String, dynamic>;
    // 왕의 자료는 kings.json 하나에서만 읽습니다.
    final Map<String, dynamic> kingData = jsonDecode(c) as Map<String, dynamic>;
    List<Span> kings(String kingdom) => <Span>[
      for (final dynamic k in kingData['kings'] as List<dynamic>)
        if (k['kingdom'] == kingdom) Span.fromJson(k as Map<String, dynamic>),
    ];

    return BibleData(events, <Lane>[
      Lane('선지자', const Color(0xFF6B4E9B), <Span>[
        for (final dynamic p in r['prophets'] as List<dynamic>)
          Span.fromJson(p as Map<String, dynamic>),
      ]),
      Lane('북이스라엘 왕', northColor, kings('north')),
      Lane('남유다 왕', southColor, kings('south')),
      Lane('주변 제국', const Color(0xFF5F6368), <Span>[
        for (final dynamic e in r['empires'] as List<dynamic>)
          for (final dynamic k in e['rulers'] as List<dynamic>)
            Span.fromJson(
              k as Map<String, dynamic>,
              prefix: e['name'] as String,
            ),
      ]),
    ], people);
  }
}

const Color northColor = Color(0xFFB4532A);
const Color southColor = Color(0xFF1F6F8B);
const Color bothColor = Color(0xFF4A4A4A);

Color kingdomColor(String k) =>
    k == 'north' ? northColor : (k == 'south' ? southColor : bothColor);

// ---------------------------------------------------------------- 화면

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late final Future<Catalog> _catalog = Catalog.load();

  @override
  Widget build(BuildContext context) {
    return StartPage(
      catalog: _catalog,
      // 시작하기를 누르면 하단 내비가 있는 화면(홈/연대기/퀴즈/사용방법)으로 갑니다.
      onStart: (BuildContext context, Catalog catalog) =>
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (BuildContext _) => MainShell(catalog: catalog),
            ),
          ),
    );
  }
}

/// 분열왕국 연대표 자료를 화면이 열릴 때 읽습니다.
class TimelineLoader extends StatefulWidget {
  const TimelineLoader({super.key, required this.people, this.listPage});
  final Map<String, String> people;
  final Widget Function()? listPage;

  @override
  State<TimelineLoader> createState() => _TimelineLoaderState();
}

class _TimelineLoaderState extends State<TimelineLoader> {
  late final Future<BibleData> _data = BibleData.load(widget.people);

  @override
  Widget build(BuildContext context) => Loading<BibleData>(
    future: _data,
    builder: (BibleData data) =>
        TimelinePage(data: data, listPage: widget.listPage),
  );
}

/// 자료를 읽는 동안 돌아가는 표시, 실패하면 오류 문구를 보여 줍니다.
class Loading<T> extends StatelessWidget {
  const Loading({super.key, required this.future, required this.builder});
  final Future<T> future;
  final Widget Function(T data) builder;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<T>(
      future: future,
      builder: (BuildContext context, AsyncSnapshot<T> snap) {
        if (snap.hasError) {
          return Scaffold(
            appBar: AppBar(),
            body: Center(child: Text('자료를 불러오지 못했습니다.\n${snap.error}')),
          );
        }
        if (!snap.hasData) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        return builder(snap.data as T);
      },
    );
  }
}

class TimelinePage extends StatefulWidget {
  const TimelinePage({super.key, required this.data, this.listPage});
  final BibleData data;

  /// 세로 사건 목록 화면 (있으면 목록 버튼이 나옵니다)
  final Widget Function()? listPage;

  @override
  State<TimelinePage> createState() => _TimelinePageState();
}

class _TimelinePageState extends State<TimelinePage> {
  static const double minYear = -950;
  static const double maxYear = -575;
  static const double maxPpy = 40; // 1년당 최대 픽셀
  static const double phonePpy = 3.2; // 폰에서 처음 열 때의 배율

  // 확대하면 더 자세한 사건이 나타나는 기준
  static const double level2At = 4;
  static const double level3At = 10;

  double _ppy = 0; // 1년당 픽셀 (0 = 아직 정해지지 않음)
  bool _userZoomed = false; // 사용자가 직접 확대·축소했는지
  double _left = minYear; // 화면 왼쪽 끝의 연도
  double _top = 0; // 세로 이동
  double _startPpy = 1;
  double _width = 1;
  double _endPad = 0; // 마지막 사건 카드가 들어갈 오른쪽 여백(픽셀)
  double _viewHeight = 1;
  double _contentHeight = 1;

  /// 감춘 줄의 제목 ('사건', '선지자', '북이스라엘 왕' ...)
  final Set<String> _hidden = <String>{};
  static const String eventsTitle = '사건';

  double get _minPpy =>
      math.max(_width - _endPad, _width * 0.4) / (maxYear - minYear);
  double _x(num year) => (year - _left) * _ppy;

  void _clamp() {
    _ppy = _ppy.clamp(_minPpy, math.max(maxPpy, _minPpy)).toDouble();
    final double maxLeft = math.max(
      minYear,
      maxYear + (_endPad - _width) / _ppy,
    );
    _left = _left.clamp(minYear, maxLeft).toDouble();
    _top = _top
        .clamp(0.0, math.max(0.0, _contentHeight - _viewHeight))
        .toDouble();
  }

  /// focalX 위치의 연도를 고정한 채 확대·축소합니다.
  void _zoomTo(double ppy, double focalX) {
    _userZoomed = true;
    final double year = _left + focalX / _ppy;
    _ppy = ppy.clamp(_minPpy, math.max(maxPpy, _minPpy)).toDouble();
    _left = year - focalX / _ppy;
    _clamp();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('분열왕국'),
        actions: <Widget>[
          if (widget.listPage != null)
            IconButton(
              tooltip: '목록으로 보기',
              icon: const Icon(Icons.view_list),
              onPressed: () => Navigator.of(context).pushReplacement(
                MaterialPageRoute<void>(
                  builder: (BuildContext _) => widget.listPage!(),
                ),
              ),
            ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(48),
          child: _laneFilter(context),
        ),
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (BuildContext context, BoxConstraints box) {
            _width = math.max(1.0, box.maxWidth);
            _viewHeight = math.max(1.0, box.maxHeight - 30);
            _endPad = 110 * _textScale(context);
            if (!_userZoomed) {
              // 직접 확대하기 전까지는 화면 폭이 바뀔 때마다 다시 맞춥니다.
              // 폰은 전체를 한 번에 보면 너무 작으므로 확대된 상태로 시작
              _ppy = _width < 600 ? phonePpy : _minPpy;
            }
            _clamp();
            final List<Widget> content = _buildContent(context);
            _clamp(); // 내용 높이가 바뀌었을 수 있으므로 다시 확인
            return Listener(
              onPointerSignal: (PointerSignalEvent e) {
                if (e is PointerScrollEvent) {
                  setState(
                    () => _zoomTo(
                      _ppy * math.exp(-e.scrollDelta.dy / 400),
                      e.localPosition.dx,
                    ),
                  );
                }
              },
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onScaleStart: (ScaleStartDetails d) => _startPpy = _ppy,
                onScaleUpdate: (ScaleUpdateDetails d) => setState(() {
                  _left -= d.focalPointDelta.dx / _ppy;
                  _top -= d.focalPointDelta.dy;
                  if (d.scale != 1) {
                    _zoomTo(_startPpy * d.scale, d.localFocalPoint.dx);
                  } else {
                    _clamp();
                  }
                }),
                child: Stack(
                  children: <Widget>[
                    Column(
                      children: <Widget>[
                        SizedBox(
                          height: 30,
                          width: double.infinity,
                          child: CustomPaint(
                            painter: RulerPainter(_left, _ppy, true),
                          ),
                        ),
                        Expanded(
                          child: ClipRect(
                            child: Stack(
                              children: <Widget>[
                                Positioned.fill(
                                  child: CustomPaint(
                                    painter: RulerPainter(_left, _ppy, false),
                                  ),
                                ),
                                Positioned(
                                  left: 0,
                                  right: 0,
                                  top: -_top,
                                  height: _contentHeight,
                                  child: Stack(children: content),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    // 다른 시대 연대표와 같이 화면 오른쪽 아래에 둡니다.
                    Positioned(right: 12, bottom: 12, child: _zoomButtons()),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  /// 축소·확대·전체 보기 버튼 (다른 시대 연대표와 같은 모양)
  Widget _zoomButtons() {
    return Material(
      elevation: 2,
      color: Colors.white,
      borderRadius: BorderRadius.circular(24),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          IconButton(
            tooltip: '축소',
            icon: const Icon(Icons.zoom_out),
            onPressed: () => setState(() => _zoomTo(_ppy / 1.6, _width / 2)),
          ),
          IconButton(
            tooltip: '확대',
            icon: const Icon(Icons.zoom_in),
            onPressed: () => setState(() => _zoomTo(_ppy * 1.6, _width / 2)),
          ),
          IconButton(
            tooltip: '전체 보기',
            icon: const Icon(Icons.fit_screen),
            onPressed: () => setState(() {
              _top = 0;
              _zoomTo(_minPpy, 0);
            }),
          ),
        ],
      ),
    );
  }

  /// 사건·선지자·왕·제국 줄을 골라 보이거나 감추는 칩 한 줄
  Widget _laneFilter(BuildContext context) {
    final List<(String, Color)> items = <(String, Color)>[
      (eventsTitle, Theme.of(context).colorScheme.primary),
      for (final Lane lane in widget.data.lanes) (lane.title, lane.color),
    ];
    return SizedBox(
      height: 48,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        children: <Widget>[
          for (final (String title, Color color) in items)
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: FilterChip(
                label: Text(title),
                selected: !_hidden.contains(title),
                showCheckmark: true,
                checkmarkColor: color,
                selectedColor: Color.alphaBlend(
                  color.withAlpha(40),
                  Colors.white,
                ),
                side: BorderSide(color: color.withAlpha(160)),
                labelStyle: TextStyle(color: color, fontSize: 13),
                visualDensity: VisualDensity.compact,
                onSelected: (bool show) => setState(() {
                  show ? _hidden.remove(title) : _hidden.add(title);
                }),
              ),
            ),
        ],
      ),
    );
  }

  double _textScale(BuildContext context) =>
      MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 2.0).toDouble();

  final Map<String, double> _labelWidths = <String, double>{};
  TextScaler? _labelScaler;

  /// 막대 이름이 화면에서 실제로 차지하는 폭(픽셀). 한 번 잰 값은 기억합니다.
  double _labelWidth(BuildContext context, String label) {
    final TextScaler scaler = MediaQuery.textScalerOf(context);
    if (scaler != _labelScaler) {
      _labelScaler = scaler;
      _labelWidths.clear();
    }
    return _labelWidths.putIfAbsent(label, () {
      final TextPainter p = TextPainter(
        text: TextSpan(
          text: label,
          style: DefaultTextStyle.of(
            context,
          ).style.merge(const TextStyle(fontSize: 13)),
        ),
        textDirection: TextDirection.ltr,
        textScaler: scaler,
        maxLines: 1,
      )..layout();
      final double width = p.width;
      p.dispose();
      return width;
    });
  }

  /// 겹치지 않는 첫 번째 줄 번호를 돌려줍니다.
  int _pack(List<double> rowEnds, double x0, double x1) {
    for (int i = 0; i < rowEnds.length; i++) {
      if (x0 >= rowEnds[i]) {
        rowEnds[i] = x1;
        return i;
      }
    }
    rowEnds.add(x1);
    return rowEnds.length - 1;
  }

  Widget _heading(String text, Color color, double y, double height) {
    return Positioned(
      left: 8,
      top: y,
      height: height,
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.bold,
          fontSize: 14,
        ),
      ),
    );
  }

  List<Widget> _buildContent(BuildContext context) {
    // 휴대폰의 큰 글씨 설정에 맞춰 줄 높이도 함께 키웁니다.
    final double s = _textScale(context);
    final double headH = 26 * s;
    final List<Widget> out = <Widget>[];
    double y = 8;

    // 1) 사건
    final bool showEvents = !_hidden.contains(eventsTitle);
    if (showEvents) {
      out.add(
        _heading(eventsTitle, Theme.of(context).colorScheme.primary, y, headH),
      );
      y += headH;
    }
    final int maxLevel = _ppy >= level3At ? 3 : (_ppy >= level2At ? 2 : 1);
    final double chipW = 136 * s;
    final double chipH = 34 * s;
    final List<double> eventRows = <double>[];
    for (final BibleEvent e
        in showEvents ? widget.data.events : <BibleEvent>[]) {
      if (e.level > maxLevel) continue;
      final double world = (e.start - minYear) * _ppy;
      final int row = _pack(eventRows, world, world + chipW + 4);
      final double x = world - (_left - minYear) * _ppy;
      if (x > _width || x + chipW < 0) continue;
      final Color c = kingdomColor(e.kingdom);
      out.add(
        Positioned(
          left: x,
          top: y + row * (chipH + 4),
          width: chipW,
          height: chipH,
          child: Material(
            color: Color.alphaBlend(c.withAlpha(30), Colors.white),
            shape: Border(left: BorderSide(color: c, width: 4)),
            child: InkWell(
              onTap: () => _showEvent(e),
              child: Padding(
                padding: const EdgeInsets.only(left: 10, right: 4),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    e.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 13, color: Colors.black87),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }
    if (showEvents) y += eventRows.length * (chipH + 4) + 12;

    // 2) 선지자, 왕, 제국
    final double barH = 30 * s;
    for (final Lane lane in widget.data.lanes) {
      if (_hidden.contains(lane.title)) continue;
      out.add(_heading(lane.title, lane.color, y, headH));
      y += headH;
      final List<double> rows = <double>[];
      final List<Span> spans = List<Span>.of(lane.spans)
        ..sort((Span a, Span b) => a.start.compareTo(b.start));
      for (final Span k in spans) {
        final double w = math.max(8.0, (k.end - k.start) * _ppy);
        final double world = (k.start - minYear) * _ppy;
        // 막대 안에 이름이 다 들어가지 않으면 막대 바깥에 적습니다.
        // 보통은 오른쪽, 연대표 끝이라 자리가 없으면 왼쪽입니다.
        final double textW = _labelWidth(context, k.label) + 2;
        final bool inside = w >= textW + 10;
        final double endWorld = (maxYear - minYear) * _ppy + _endPad;
        final bool fitsRight = world + w + 6 + textW <= endWorld;
        final double before = inside || fitsRight ? 0 : textW + 6;
        final double after = inside || !fitsRight ? 0 : textW + 6;
        final double total = before + w + after;
        final int row = _pack(rows, world - before, world - before + total);
        final double x = _x(k.start);
        if (x - before > _width || x - before + total < 0) continue;
        final double shared = k.soleStart == null
            ? 0
            : (k.soleStart! - k.start) * _ppy;
        // 막대가 화면 왼쪽으로 나가도 이름은 계속 보이게 합니다.
        final double textLeft = inside
            ? math.min(math.max(0.0, -x), w - textW - 10) + 5
            : (fitsRight ? w + 3 : 0);
        out.add(
          Positioned(
            left: x - before,
            top: y + row * (barH + 3),
            width: total,
            height: barH,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => _showSpan(k, lane),
              child: Stack(
                children: <Widget>[
                  Positioned(
                    left: before,
                    top: 0,
                    bottom: 0,
                    width: w - 1,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: lane.color,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                  ),
                  // 공동·경쟁 통치 기간은 밝게 표시
                  if (shared > 0)
                    Positioned(
                      left: before,
                      top: 0,
                      bottom: 0,
                      width: shared,
                      child: ColoredBox(color: Colors.white.withAlpha(70)),
                    ),
                  Positioned(
                    left: textLeft,
                    top: 0,
                    bottom: 0,
                    width: textW,
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        k.label,
                        maxLines: 1,
                        softWrap: false,
                        overflow: TextOverflow.visible,
                        style: TextStyle(
                          color: inside ? Colors.white : lane.color,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }
      y += rows.length * (barH + 3) + 12;
    }
    _contentHeight = y + 70; // 아래쪽 확대 버튼에 가리지 않게
    return out;
  }

  // -------------------------------------------------------------- 카드

  void _sheet(List<Widget> children) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (BuildContext context) => ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.75,
        ),
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            20,
            0,
            20,
            28 + MediaQuery.viewPaddingOf(context).bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: children,
          ),
        ),
      ),
    );
  }

  Widget _title(String text, String sub) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: <Widget>[
      Text(
        text,
        style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
      ),
      const SizedBox(height: 4),
      Text(sub, style: const TextStyle(fontSize: 15)),
      const SizedBox(height: 14),
    ],
  );

  Widget _label(String text) => Padding(
    padding: const EdgeInsets.only(top: 14, bottom: 4),
    child: Text(text, style: const TextStyle(fontWeight: FontWeight.bold)),
  );

  void _showEvent(BibleEvent e) {
    _sheet(<Widget>[
      _title(e.title, e.dateText),
      Text(
        e.summary,
        style: const TextStyle(
          fontSize: 17,
          height: 1.6,
          fontWeight: FontWeight.w600,
        ),
      ),
      if (e.detail != null) ...<Widget>[
        const SizedBox(height: 10),
        Text(e.detail!, style: const TextStyle(fontSize: 16, height: 1.7)),
      ],
      _label('본문'),
      RefLines(e.refs),
      _label('인물'),
      Text(
        e.people.map(widget.data.nameOf).join(', '),
        style: const TextStyle(fontSize: 16),
      ),
    ]);
  }

  void _showSpan(Span k, Lane lane) {
    final List<BibleEvent> related = widget.data.events
        .where((BibleEvent e) => e.people.contains(k.id))
        .toList();
    _sheet(<Widget>[
      _title(
        k.label,
        '${lane.title} · ${yearText(k.start, k.end, approx: k.approx)}',
      ),
      if (k.soleStart != null) Text('단독 통치: ${yearText(k.soleStart!, k.end)}'),
      if (k.note != null) Text(k.note!),
      if (k.kings.isNotEmpty) ...<Widget>[
        _label('활동 당시의 왕'),
        Text(
          k.kings.map(widget.data.nameOf).join(', '),
          style: const TextStyle(fontSize: 16),
        ),
      ],
      if (k.prophets.isNotEmpty) ...<Widget>[
        _label('함께한 선지자'),
        Text(
          k.prophets.map(widget.data.nameOf).join(', '),
          style: const TextStyle(fontSize: 16),
        ),
      ],
      if (k.refs.isNotEmpty) ...<Widget>[
        _label('본문'),
        RefLines(k.refs),
      ],
      if (related.isNotEmpty) _label('관련 사건'),
      for (final BibleEvent e in related)
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(e.title),
          subtitle: Text(e.dateText),
          onTap: () {
            Navigator.of(context).pop();
            _showEvent(e);
          },
        ),
    ]);
  }
}

/// 연도 눈금. labels가 true면 글자, false면 세로선을 그립니다.
class RulerPainter extends CustomPainter {
  RulerPainter(this.left, this.ppy, this.labels);
  final double left;
  final double ppy;
  final bool labels;

  @override
  void paint(Canvas canvas, Size size) {
    int step = 100;
    for (final int s in <int>[5, 10, 20, 50]) {
      if (s * ppy >= 64) {
        step = s;
        break;
      }
    }
    final Paint line = Paint()
      ..color = const Color(0x22000000)
      ..strokeWidth = 1;
    int year = (left / step).ceil() * step;
    while ((year - left) * ppy <= size.width) {
      final double x = (year - left) * ppy;
      if (labels) {
        final TextPainter tp = TextPainter(
          text: TextSpan(
            text: '전 ${-year}',
            style: const TextStyle(fontSize: 13, color: Colors.black87),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(canvas, Offset(x + 3, 7));
      }
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), line);
      year += step;
    }
  }

  @override
  bool shouldRepaint(RulerPainter old) =>
      old.left != left || old.ppy != ppy || old.labels != labels;
}
