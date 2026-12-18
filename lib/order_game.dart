// 사건 순서 맞추기 게임
import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'catalog.dart';
import 'era_page.dart' show showEventSheet;

/// 섞인 사건들을 끌어서 일어난 순서대로 놓는 게임
class OrderGamePage extends StatefulWidget {
  const OrderGamePage({super.key, required this.catalog, this.era});

  final Catalog catalog;

  /// 처음 고른 시대 (null = 모든 시대)
  final Era? era;

  @override
  State<OrderGamePage> createState() => _OrderGamePageState();
}

class _OrderGamePageState extends State<OrderGamePage> {
  static const int count = 5; // 한 판에 나오는 사건 수

  final math.Random _rng = math.Random();
  late Era? _era = widget.era;
  late final Map<String, Era> _eraOf = <String, Era>{
    for (final Era era in widget.catalog.eras)
      for (final StoryEvent e
          in widget.catalog.events[era.id] ?? <StoryEvent>[])
        e.id: era,
  };

  List<StoryEvent> _items = <StoryEvent>[];
  List<StoryEvent> _answer = <StoryEvent>[];
  bool _checked = false;
  bool _revealed = false; // 정답 순서 보기를 눌렀는지
  int _score = 0; // 확인할 때 제자리에 있던 수
  int _rounds = 0; // 확인한 판 수
  int _perfect = 0; // 모두 맞힌 판 수
  int _streak = 0; // 연속으로 모두 맞힌 판 수

  @override
  void initState() {
    super.initState();
    _newRound();
  }

  List<StoryEvent> get _pool => _era == null
      ? <StoryEvent>[
          for (final List<StoryEvent> l in widget.catalog.events.values) ...l,
        ]
      : widget.catalog.events[_era!.id] ?? <StoryEvent>[];

  /// 이야기 순서와 연도 순서가 어긋나는 사건이 함께 나오지 않게 합니다.
  /// (예: 분열왕국에서 여호사밧은 아합의 죽음 뒤에 나오지만 더 이른 시기)
  bool _fair(List<StoryEvent> sorted) {
    for (int i = 0; i < sorted.length; i++) {
      for (int j = i + 1; j < sorted.length; j++) {
        final int? a = sorted[i].year;
        final int? b = sorted[j].year;
        if (a != null && b != null && a > b) return false;
      }
    }
    return true;
  }

  void _newRound() {
    final List<StoryEvent> pool = _pool;
    final int n = math.min(count, pool.length);
    List<StoryEvent> pick = <StoryEvent>[];
    for (int tries = 0; tries < 200; tries++) {
      pick = (List<StoryEvent>.of(pool)..shuffle(_rng)).take(n).toList();
      if (_fair(_sorted(pick))) break;
    }
    _answer = _sorted(pick);
    // 처음부터 정답 순서로 나오지 않게 섞습니다.
    do {
      pick.shuffle(_rng);
    } while (n > 1 && _same(pick, _answer));
    _items = pick;
    _checked = false;
    _revealed = false;
  }

  List<StoryEvent> _sorted(List<StoryEvent> l) =>
      List<StoryEvent>.of(l)
        ..sort((StoryEvent a, StoryEvent b) => a.order.compareTo(b.order));

  bool _same(List<StoryEvent> a, List<StoryEvent> b) {
    for (int i = 0; i < a.length; i++) {
      if (a[i].id != b[i].id) return false;
    }
    return true;
  }

  int get _correct => <int>[
    for (int i = 0; i < _items.length; i++)
      if (_items[i].id == _answer[i].id) i,
  ].length;

  void _check() {
    setState(() {
      _checked = true;
      _score = _correct;
      _rounds++;
      if (_score == _items.length) {
        _perfect++;
        _streak++;
      } else {
        _streak = 0;
      }
    });
  }

  void _setEra(Era? era) {
    setState(() {
      _era = era;
      _newRound();
    });
  }

  @override
  Widget build(BuildContext context) {
    final Color color = _era?.color ?? Theme.of(context).colorScheme.primary;
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 48,
        title: const Text('순서 맞추기'),
        backgroundColor: Color.alphaBlend(color.withAlpha(40), Colors.white),
        actions: <Widget>[
          Center(
            child: Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Text(
                '$_perfect / $_rounds',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: <Widget>[
            _scopeChips(),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
              child: Text(
                _checked ? _resultText() : '먼저 일어난 사건이 위로 오도록 끌어 놓으세요.',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: _checked ? FontWeight.bold : FontWeight.normal,
                  color: _checked
                      ? (_score == _items.length
                            ? Colors.green.shade700
                            : Colors.black87)
                      : Colors.black54,
                ),
              ),
            ),
            Expanded(child: _list(color)),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: _buttons(),
            ),
          ],
        ),
      ),
    );
  }

  String _resultText() {
    final int c = _score;
    if (c == _items.length) {
      return _streak > 1 ? '모두 맞혔습니다! $_streak판 연속 정답' : '모두 맞혔습니다!';
    }
    return '${_items.length}개 중 $c개가 제자리에 있었습니다. '
        '${_revealed ? '지금은 정답 순서입니다. ' : ''}'
        '사건을 누르면 설명을 볼 수 있습니다.';
  }

  Widget _scopeChips() {
    return SizedBox(
      height: 44,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        children: <Widget>[
          _chip('모든 시대', null, Theme.of(context).colorScheme.primary),
          for (final Era era in widget.catalog.eras)
            _chip(era.name, era, era.color),
        ],
      ),
    );
  }

  Widget _chip(String label, Era? era, Color color) {
    final bool selected = _era?.id == era?.id;
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        showCheckmark: false,
        selectedColor: Color.alphaBlend(color.withAlpha(60), Colors.white),
        side: BorderSide(color: color.withAlpha(selected ? 220 : 120)),
        labelStyle: TextStyle(
          color: color,
          fontSize: 13,
          fontWeight: selected ? FontWeight.bold : FontWeight.normal,
        ),
        visualDensity: VisualDensity.compact,
        onSelected: (_) => _setEra(era),
      ),
    );
  }

  // 남은 높이를 5칸으로 나눠 스크롤 없이 모든 보기가 보이게 한다.
  Widget _list(Color color) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints box) {
        final double extent = ((box.maxHeight - 4) / _items.length).clamp(
          44.0,
          68.0,
        );
        return _reorderList(color, extent);
      },
    );
  }

  Widget _reorderList(Color color, double extent) {
    return ReorderableListView.builder(
      buildDefaultDragHandles: false,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      itemCount: _items.length,
      onReorder: (int from, int to) {
        if (_checked) return;
        setState(() {
          if (to > from) to--;
          _items.insert(to, _items.removeAt(from));
        });
      },
      itemBuilder: (BuildContext context, int i) {
        final StoryEvent e = _items[i];
        final Era? era = _eraOf[e.id];
        final Widget card = _card(i, e, era?.color ?? color, extent);
        return Container(
          key: ValueKey<String>(e.id),
          height: extent,
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: _checked
              ? card
              : ReorderableDelayedDragStartListener(index: i, child: card),
        );
      },
    );
  }

  Widget _card(int i, StoryEvent e, Color eraColor, double extent) {
    final bool small = extent < 56;
    final bool right = _checked && _answer[i].id == e.id;
    final Color border = !_checked
        ? Colors.black12
        : (right ? Colors.green.shade600 : Colors.red.shade400);
    final int answerPos = _answer.indexWhere((StoryEvent a) => a.id == e.id);
    final Era? era = _eraOf[e.id];

    return Material(
      color: !_checked
          ? Colors.white
          : (right ? Colors.green.shade50 : Colors.red.shade50),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(color: border, width: _checked ? 2 : 1),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: _checked
            ? () => showEventSheet(context, widget.catalog, e)
            : null,
        child: Container(
          // 왼쪽 띠: 시대 색
          decoration: BoxDecoration(
            border: Border(left: BorderSide(color: eraColor, width: 6)),
          ),
          padding: const EdgeInsets.fromLTRB(8, 0, 4, 0),
          child: Row(
            children: <Widget>[
              CircleAvatar(
                radius: small ? 13 : 15,
                backgroundColor: eraColor,
                foregroundColor: Colors.white,
                child: Text(
                  '${i + 1}',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      e.title,
                      maxLines: _checked || small ? 1 : 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: small ? 15 : 16,
                        fontWeight: FontWeight.bold,
                        height: 1.2,
                      ),
                    ),
                    if (!_checked && _era == null && era != null)
                      Text(
                        era.name,
                        maxLines: 1,
                        style: TextStyle(
                          fontSize: small ? 12 : 13,
                          height: 1.2,
                          color: eraColor,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    if (_checked) ...<Widget>[
                      Text(
                        <String>[
                          if (!right) '정답: ${answerPos + 1}번째',
                          if (_era == null && era != null) era.name,
                          if (e.dateText != null)
                            e.dateText!
                          else if (e.refs.isNotEmpty)
                            e.refs.first,
                        ].join(' · '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: small ? 12 : 13,
                          height: 1.2,
                          color: Colors.black54,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (_checked)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Icon(
                    right ? Icons.check_circle : Icons.cancel,
                    color: border,
                  ),
                )
              else
                ReorderableDragStartListener(
                  index: i,
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    child: Icon(Icons.drag_handle, color: Colors.black45),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buttons() {
    if (!_checked) {
      return SizedBox(
        width: double.infinity,
        child: FilledButton(
          onPressed: _check,
          style: FilledButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 10),
          ),
          child: const Text('정답 확인', style: TextStyle(fontSize: 16)),
        ),
      );
    }
    final bool perfect = _score == _items.length;
    return Row(
      children: <Widget>[
        if (!perfect && !_revealed) ...<Widget>[
          Expanded(
            child: OutlinedButton(
              onPressed: () => setState(() {
                _items = List<StoryEvent>.of(_answer);
                _revealed = true;
              }),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 10),
              ),
              child: const Text('정답 순서 보기'),
            ),
          ),
          const SizedBox(width: 8),
        ],
        Expanded(
          child: FilledButton(
            onPressed: () => setState(_newRound),
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 10),
            ),
            child: const Text('다음 문제', style: TextStyle(fontSize: 16)),
          ),
        ),
      ],
    );
  }
}
