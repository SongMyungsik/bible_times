// 연도가 없는 시대의 연대표: 가로축은 사건 순서, 눈금은 본문 위치
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import 'catalog.dart';
import 'era_page.dart' show showEventSheet;

class SequenceTimeline extends StatefulWidget {
  const SequenceTimeline({super.key, required this.catalog, required this.era});

  final Catalog catalog;
  final Era era;

  @override
  State<SequenceTimeline> createState() => _SequenceTimelineState();
}

/// 한 인물이 등장하는 사건 번호들
class _Person {
  _Person(this.id, this.name, this.slots);
  final String id;
  final String name;
  final List<int> slots; // 오름차순
  int get first => slots.first;
  int get last => slots.last;
}

class _SequenceTimelineState extends State<SequenceTimeline> {
  static const double maxPps = 220; // 사건 한 칸의 최대 폭(픽셀)
  static const int maxPeople = 14; // 인물 막대 최대 개수
  static const int maxChipRows = 4; // 이보다 줄이 많이 필요하면 작은 칸으로 표시

  late final List<StoryEvent> _events =
      widget.catalog.events[widget.era.id] ?? <StoryEvent>[];
  late final List<_Person> _people = _findPeople();

  double _pps = 0; // 사건 한 칸의 폭 (0 = 아직 정해지지 않음)
  bool _userZoomed = false;
  double _left = 0; // 화면 왼쪽 끝의 사건 번호(소수)
  double _top = 0;
  double _startPps = 1;
  double _width = 1;
  double _viewHeight = 1;
  double _contentHeight = 1;
  double _chipW = 136;

  int get _n => math.max(1, _events.length);
  double get _minPps => _width / _n;
  int get _chipRows => ((_chipW + 4) / _pps).ceil();
  bool get _compact => _chipRows > maxChipRows;

  /// 마지막 사건 카드가 잘리지 않도록 오른쪽에 더 둘 폭(칸 단위)
  double get _endSlots =>
      _compact ? 0 : math.max(0.0, (_chipW + 4 - _pps) / _pps);

  List<_Person> _findPeople() {
    final Map<String, List<int>> slots = <String, List<int>>{};
    for (int i = 0; i < _events.length; i++) {
      for (final String p in _events[i].people.toSet()) {
        (slots[p] ??= <int>[]).add(i);
      }
    }
    // 두 번 이상 등장한 인물이 적은 시대(중간기 등)는 한 번 나온 인물도 보여 줍니다.
    final int repeated = slots.values
        .where((List<int> v) => v.length >= 2)
        .length;
    final int minCount = repeated >= 4 ? 2 : 1;
    final List<MapEntry<String, List<int>>> top =
        slots.entries
            .where(
              (MapEntry<String, List<int>> e) => e.value.length >= minCount,
            )
            .toList()
          ..sort(
            (MapEntry<String, List<int>> a, MapEntry<String, List<int>> b) =>
                b.value.length.compareTo(a.value.length),
          );
    return <_Person>[
      for (final MapEntry<String, List<int>> e in top.take(maxPeople))
        _Person(e.key, widget.catalog.personName(e.key), e.value),
    ]..sort((_Person a, _Person b) => a.first.compareTo(b.first));
  }

  void _clamp() {
    _pps = _pps.clamp(_minPps, math.max(maxPps, _minPps)).toDouble();
    final double maxLeft = math.max(0.0, _n + _endSlots - _width / _pps);
    _left = _left.clamp(0.0, maxLeft).toDouble();
    _top = _top
        .clamp(0.0, math.max(0.0, _contentHeight - _viewHeight))
        .toDouble();
  }

  void _zoomTo(double pps, double focalX) {
    _userZoomed = true;
    final double slot = _left + focalX / _pps;
    _pps = pps.clamp(_minPps, math.max(maxPps, _minPps)).toDouble();
    _left = slot - focalX / _pps;
    _clamp();
  }

  double _x(num slot) => (slot - _left) * _pps;

  @override
  Widget build(BuildContext context) {
    if (_events.isEmpty) {
      return const Center(child: Text('이 시대의 사건 자료가 없습니다.'));
    }
    final double s = _textScale(context);
    _chipW = 136 * s;
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints box) {
        _width = math.max(1.0, box.maxWidth);
        _viewHeight = math.max(1.0, box.maxHeight - 30);
        if (!_userZoomed) {
          // 처음에는 사건 카드가 세 줄로 엇갈려 놓이는 배율로 시작합니다.
          _pps = math.max(_minPps, (_chipW + 4) / 3);
        }
        _clamp();
        final List<Widget> content = _buildContent(context, s);
        _clamp();
        final List<_Mark> marks = _rulerMarks(s);
        return Listener(
          onPointerSignal: (PointerSignalEvent e) {
            if (e is PointerScrollEvent) {
              setState(
                () => _zoomTo(
                  _pps * math.exp(-e.scrollDelta.dy / 400),
                  e.localPosition.dx,
                ),
              );
            }
          },
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onScaleStart: (ScaleStartDetails d) => _startPps = _pps,
            onScaleUpdate: (ScaleUpdateDetails d) => setState(() {
              _left -= d.focalPointDelta.dx / _pps;
              _top -= d.focalPointDelta.dy;
              if (d.scale != 1) {
                _zoomTo(_startPps * d.scale, d.localFocalPoint.dx);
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
                        painter: _MarkPainter(marks, _left, _pps, true),
                      ),
                    ),
                    Expanded(
                      child: ClipRect(
                        child: Stack(
                          children: <Widget>[
                            Positioned.fill(
                              child: CustomPaint(
                                painter: _MarkPainter(
                                  marks,
                                  _left,
                                  _pps,
                                  false,
                                ),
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
                Positioned(right: 12, bottom: 12, child: _zoomButtons()),
              ],
            ),
          ),
        );
      },
    );
  }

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
            onPressed: () => setState(() => _zoomTo(_pps / 1.6, _width / 2)),
          ),
          IconButton(
            tooltip: '확대',
            icon: const Icon(Icons.zoom_in),
            onPressed: () => setState(() => _zoomTo(_pps * 1.6, _width / 2)),
          ),
          IconButton(
            tooltip: '전체 보기',
            icon: const Icon(Icons.fit_screen),
            onPressed: () => setState(() {
              _top = 0;
              _zoomTo(_minPps, 0);
            }),
          ),
        ],
      ),
    );
  }

  // ------------------------------------------------------------ 눈금

  /// 책이 바뀌는 곳을 먼저, 그다음 장이 바뀌는 곳을 겹치지 않게 고릅니다.
  List<_Mark> _rulerMarks(double s) {
    final double gap = 96 * s / _pps; // 칸 단위의 최소 간격
    final List<int> bookStarts = <int>[];
    final List<int> chapterStarts = <int>[];
    String? lastPlace;
    String? lastBook;
    for (int i = 0; i < _events.length; i++) {
      final String? place = _events[i].place;
      if (place == null || place == lastPlace) continue;
      final String book = place.substring(0, place.lastIndexOf(' '));
      (book == lastBook ? chapterStarts : bookStarts).add(i);
      lastPlace = place;
      lastBook = book;
    }
    final List<int> chosen = <int>[];
    for (final int i in <int>[...bookStarts, ...chapterStarts]) {
      if (chosen.every((int c) => (c - i).abs() >= gap)) chosen.add(i);
    }
    chosen.sort();
    return <_Mark>[for (final int i in chosen) _Mark(i, _events[i].place!)];
  }

  // ------------------------------------------------------------ 내용

  double _textScale(BuildContext context) =>
      MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 2.0).toDouble();

  Widget _heading(String text, String? hint, double y, double h) {
    return Positioned(
      left: 8,
      right: 8,
      top: y,
      height: h,
      child: Text.rich(
        TextSpan(
          children: <InlineSpan>[
            TextSpan(
              text: text,
              style: TextStyle(
                color: widget.era.color,
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
            if (hint != null)
              TextSpan(
                text: '   $hint',
                style: const TextStyle(fontSize: 12, color: Colors.black54),
              ),
          ],
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }

  List<Widget> _buildContent(BuildContext context, double s) {
    final Color c = widget.era.color;
    final double headH = 26 * s;
    final double chipH = 34 * s;
    final List<Widget> out = <Widget>[];
    double y = 8;

    // 1) 사건
    out.add(_heading('사건', _compact ? '확대하면 제목이 보입니다' : null, y, headH));
    y += headH;
    final int rows = _compact ? 1 : _chipRows;
    for (int i = 0; i < _events.length; i++) {
      final StoryEvent e = _events[i];
      final double x = _x(i);
      final double w = _compact ? math.max(2.0, _pps - 2) : _chipW;
      if (x > _width || x + w < 0) continue;
      out.add(
        Positioned(
          left: x,
          top: y + (i % rows) * (chipH + 4),
          width: w,
          height: chipH,
          child: _compact ? _dot(e, i, w, c) : _chip(e, i, c),
        ),
      );
    }
    y += rows * (chipH + 4) + 14;

    // 2) 인물
    if (_people.isNotEmpty) {
      out.add(_heading('인물', '막대: 처음~마지막 등장 · 진한 칸: 등장한 사건', y, headH));
      y += headH;
      final double barH = 26 * s;
      final List<double> rowEnds = <double>[];
      final double endWorld = (_n + _endSlots) * _pps;
      for (final _Person p in _people) {
        final double w = (p.last - p.first + 1) * _pps;
        final double world = p.first * _pps;
        final double textW = _labelWidth(context, p.name) + 12;
        final bool inside = w >= textW + 4;
        final bool fitsRight = world + w + 4 + textW <= endWorld;
        final double before = inside || fitsRight ? 0 : textW + 4;
        final double after = inside || !fitsRight ? 0 : textW + 4;
        final double total = before + w + after;
        final int row = _pack(rowEnds, world - before, world - before + total);
        final double x = _x(p.first);
        if (x - before > _width || x - before + total < 0) continue;
        // 막대가 화면 왼쪽으로 나가도 이름은 계속 보이게 합니다.
        final double textLeft = inside
            ? before + math.min(math.max(0.0, -x), w - textW)
            : (fitsRight ? w + 4 : 0);
        out.add(
          Positioned(
            left: x - before,
            top: y + row * (barH + 4),
            width: total,
            height: barH,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => _showPerson(p),
              child: Stack(
                children: <Widget>[
                  Positioned(
                    left: before,
                    top: 0,
                    bottom: 0,
                    width: w,
                    child: Container(
                      clipBehavior: Clip.hardEdge,
                      decoration: BoxDecoration(
                        color: c.withAlpha(45),
                        borderRadius: BorderRadius.circular(3),
                      ),
                      child: Stack(
                        children: <Widget>[
                          for (final int slot in p.slots)
                            Positioned(
                              left: (slot - p.first) * _pps,
                              top: 0,
                              bottom: 0,
                              width: math.max(2.0, _pps - 1),
                              child: ColoredBox(color: c.withAlpha(200)),
                            ),
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    left: textLeft,
                    top: 3,
                    bottom: 3,
                    width: textW,
                    child: Container(
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: Colors.white.withAlpha(inside ? 225 : 0),
                        borderRadius: BorderRadius.circular(3),
                      ),
                      child: Text(
                        p.name,
                        maxLines: 1,
                        softWrap: false,
                        overflow: TextOverflow.visible,
                        style: TextStyle(
                          fontSize: 13,
                          color: inside ? Colors.black87 : c,
                          fontWeight: FontWeight.w600,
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
      y += rowEnds.length * (barH + 4) + 14;
    }
    _contentHeight = y + 70; // 아래쪽 확대 버튼에 가리지 않게
    return out;
  }

  /// 확대된 상태의 사건 카드
  Widget _chip(StoryEvent e, int i, Color c) {
    final Color edge = e.hasBiblical ? c : Colors.black38;
    return Material(
      color: Color.alphaBlend(edge.withAlpha(30), Colors.white),
      shape: Border(left: BorderSide(color: edge, width: 4)),
      child: InkWell(
        onTap: () => showEventSheet(context, widget.catalog, e),
        child: Padding(
          padding: const EdgeInsets.only(left: 10, right: 4),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Text.rich(
              TextSpan(
                children: <InlineSpan>[
                  // 엇갈린 줄에서도 읽는 순서를 알 수 있게 번호를 붙입니다.
                  TextSpan(
                    text: '${i + 1} ',
                    style: TextStyle(
                      fontSize: 12,
                      color: edge,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  TextSpan(text: e.title),
                ],
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 13, color: Colors.black87),
            ),
          ),
        ),
      ),
    );
  }

  /// 축소된 상태의 사건 칸 (번호만)
  Widget _dot(StoryEvent e, int i, double w, Color c) {
    return Material(
      color: e.hasBiblical ? c.withAlpha(200) : Colors.black26,
      borderRadius: BorderRadius.circular(2),
      child: InkWell(
        onTap: () => showEventSheet(context, widget.catalog, e),
        child: w >= 18
            ? Center(
                child: Text(
                  '${i + 1}',
                  maxLines: 1,
                  style: const TextStyle(fontSize: 11, color: Colors.white),
                ),
              )
            : null,
      ),
    );
  }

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

  final Map<String, double> _labelWidths = <String, double>{};
  TextScaler? _labelScaler;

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
          style: DefaultTextStyle.of(context).style.merge(
            const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          ),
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

  void _showPerson(_Person p) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (BuildContext sheet) => ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(sheet).height * 0.75,
        ),
        child: ListView(
          shrinkWrap: true,
          padding: EdgeInsets.fromLTRB(
            20,
            0,
            20,
            28 + MediaQuery.viewPaddingOf(sheet).bottom,
          ),
          children: <Widget>[
            Text(
              p.name,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text(
              '${widget.era.name} 시대의 사건 ${p.slots.length}개에 등장',
              style: const TextStyle(fontSize: 15),
            ),
            const SizedBox(height: 8),
            for (final int i in p.slots)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: CircleAvatar(
                  radius: 14,
                  backgroundColor: widget.era.color.withAlpha(40),
                  child: Text(
                    '${i + 1}',
                    style: TextStyle(fontSize: 12, color: widget.era.color),
                  ),
                ),
                title: Text(_events[i].title),
                subtitle: _events[i].refs.isEmpty
                    ? null
                    : Text(_events[i].refs.first),
                onTap: () {
                  Navigator.of(sheet).pop();
                  showEventSheet(context, widget.catalog, _events[i]);
                },
              ),
          ],
        ),
      ),
    );
  }
}

class _Mark {
  const _Mark(this.slot, this.text);
  final int slot;
  final String text;
}

/// 본문 위치 눈금. labels가 true면 글자, false면 세로선을 그립니다.
class _MarkPainter extends CustomPainter {
  _MarkPainter(this.marks, this.left, this.pps, this.labels);
  final List<_Mark> marks;
  final double left;
  final double pps;
  final bool labels;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint line = Paint()
      ..color = const Color(0x22000000)
      ..strokeWidth = 1;
    for (final _Mark m in marks) {
      final double x = (m.slot - left) * pps;
      if (x > size.width || x < -200) continue;
      if (labels) {
        final TextPainter tp = TextPainter(
          text: TextSpan(
            text: m.text,
            style: const TextStyle(fontSize: 13, color: Colors.black87),
          ),
          textDirection: TextDirection.ltr,
          maxLines: 1,
        )..layout();
        tp.paint(canvas, Offset(x + 3, 7));
        tp.dispose();
      }
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), line);
    }
  }

  @override
  bool shouldRepaint(_MarkPainter old) =>
      old.left != left ||
      old.pps != pps ||
      old.marks.length != marks.length ||
      old.labels != labels;
}
