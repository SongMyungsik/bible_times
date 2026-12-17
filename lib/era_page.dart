// 시대 목록 화면과 시대별 이야기 화면
import 'package:flutter/material.dart';

import 'bible_link.dart';
import 'catalog.dart';
import 'order_game.dart';
import 'sequence_timeline.dart';

/// 첫 화면: 11개 시대를 차례로 보여 줍니다.
class EraListPage extends StatelessWidget {
  const EraListPage({super.key, required this.catalog, this.customPage});

  final Catalog catalog;

  /// 따로 만든 화면이 있는 시대(예: 분열왕국 연대표)는 그 화면을 돌려줍니다.
  final Widget? Function(Era era)? customPage;

  static void open(
    BuildContext context,
    Catalog catalog,
    Era era,
    Widget? Function(Era era)? customPage,
  ) {
    final Widget page =
        customPage?.call(era) ??
        EraPage(catalog: catalog, era: era, customPage: customPage);
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (BuildContext _) => page));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('성경 연대기'),
        actions: <Widget>[_gameButton(context, catalog, null)],
      ),
      body: ListView.builder(
        // 폰 아래쪽 시스템 버튼에 가리지 않게 그 높이만큼 더 띄웁니다.
        padding: EdgeInsets.fromLTRB(
          12,
          8,
          12,
          24 + MediaQuery.viewPaddingOf(context).bottom,
        ),
        itemCount: catalog.eras.length,
        itemBuilder: (BuildContext context, int i) {
          final Era era = catalog.eras[i];
          final bool timeline = customPage?.call(era) != null;
          return Card(
            clipBehavior: Clip.antiAlias,
            margin: const EdgeInsets.symmetric(vertical: 5),
            // 시대 색을 옅게 깐 배경
            color: Color.alphaBlend(era.color.withAlpha(28), Colors.white),
            surfaceTintColor: Colors.transparent,
            child: InkWell(
              onTap: () => open(context, catalog, era, customPage),
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Container(width: 6, color: era.color),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Row(
                              children: <Widget>[
                                Text(
                                  '${era.order}',
                                  style: TextStyle(
                                    color: era.color,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    era.name,
                                    style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                if (timeline) _Tag('연대표', era.color),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              era.period,
                              style: const TextStyle(
                                fontSize: 13,
                                color: Colors.black54,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              era.summary,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 15, height: 1.4),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// 한 시대의 화면: 사건 순서 연대표, 또는 세로 목록
class EraPage extends StatefulWidget {
  const EraPage({
    super.key,
    required this.catalog,
    required this.era,
    this.customPage,
    this.timeline = true,
  });

  final Catalog catalog;
  final Era era;
  final Widget? Function(Era era)? customPage;
  final bool timeline; // 처음에 연대표로 보여 줄지

  @override
  State<EraPage> createState() => _EraPageState();
}

class _EraPageState extends State<EraPage> {
  late bool _timeline = widget.timeline;

  Catalog get catalog => widget.catalog;
  Era get era => widget.era;
  Widget? Function(Era era)? get customPage => widget.customPage;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(era.name),
            Text(
              era.period,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12, color: Colors.black54),
            ),
          ],
        ),
        backgroundColor: Color.alphaBlend(
          era.color.withAlpha(40),
          Colors.white,
        ),
        actions: <Widget>[
          _gameButton(context, catalog, era),
          IconButton(
            tooltip: _timeline ? '목록으로 보기' : '연대표로 보기',
            icon: Icon(_timeline ? Icons.view_list : Icons.view_timeline),
            onPressed: () {
              // 따로 만든 연대표가 있는 시대(분열왕국)는 그 화면으로 바꿉니다.
              final Widget? custom = _timeline ? null : customPage?.call(era);
              if (custom != null) {
                Navigator.of(context).pushReplacement(
                  MaterialPageRoute<void>(builder: (BuildContext _) => custom),
                );
              } else {
                setState(() => _timeline = !_timeline);
              }
            },
          ),
        ],
      ),
      body: _timeline
          ? SafeArea(
              child: SequenceTimeline(catalog: catalog, era: era),
            )
          : _list(context),
    );
  }

  Widget _list(BuildContext context) {
    final List<StoryEvent> events = catalog.events[era.id] ?? <StoryEvent>[];
    final List<Ruler> rulers = catalog.rulers[era.id] ?? <Ruler>[];
    final int i = catalog.eras.indexOf(era);
    final Era? prev = i > 0 ? catalog.eras[i - 1] : null;
    final Era? next = i < catalog.eras.length - 1 ? catalog.eras[i + 1] : null;

    return ListView(
      padding: EdgeInsets.only(
        bottom: 24 + MediaQuery.viewPaddingOf(context).bottom,
      ),
      children: <Widget>[
        _header(),
        if (rulers.isNotEmpty) _rulers(rulers),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
          child: Text(
            '사건 ${events.length}개',
            style: TextStyle(
              color: era.color,
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
          ),
        ),
        for (int k = 0; k < events.length; k++)
          _EventRow(
            event: events[k],
            color: era.color,
            first: k == 0,
            last: k == events.length - 1,
            onTap: () => showEventSheet(context, catalog, events[k]),
          ),
        const SizedBox(height: 16),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            children: <Widget>[
              if (prev != null)
                Expanded(child: _navButton(context, prev, false)),
              if (prev != null && next != null) const SizedBox(width: 8),
              if (next != null)
                Expanded(child: _navButton(context, next, true)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _header() {
    return Container(
      color: Color.alphaBlend(era.color.withAlpha(20), Colors.white),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            era.period,
            style: const TextStyle(fontSize: 14, color: Colors.black54),
          ),
          const SizedBox(height: 8),
          Text(era.summary, style: const TextStyle(fontSize: 16, height: 1.5)),
          if (era.books.isNotEmpty) ...<Widget>[
            const SizedBox(height: 12),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: <Widget>[
                for (final String b in era.books) _Tag(b, era.color),
              ],
            ),
          ],
          if (era.keyPeople.isNotEmpty) ...<Widget>[
            const SizedBox(height: 10),
            Text(
              '주요 인물: ${era.keyPeople.map(catalog.personName).join(', ')}',
              style: const TextStyle(fontSize: 14),
            ),
          ],
        ],
      ),
    );
  }

  Widget _rulers(List<Ruler> rulers) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            '왕',
            style: TextStyle(
              color: era.color,
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 6),
          for (final Ruler r in rulers)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  SizedBox(
                    width: 64,
                    child: Text(
                      r.name,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      '${yearText(r.start, r.end, approx: true)}'
                      '${r.note == null ? '' : '\n${r.note}'}',
                      style: const TextStyle(fontSize: 14, height: 1.4),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _navButton(BuildContext context, Era target, bool forward) {
    return OutlinedButton(
      onPressed: () {
        // 목록으로 보는 중이면 다음 시대도 목록으로 엽니다.
        final Widget page =
            (_timeline ? customPage?.call(target) : null) ??
            EraPage(
              catalog: catalog,
              era: target,
              customPage: customPage,
              timeline: _timeline,
            );
        Navigator.of(context).pushReplacement(
          MaterialPageRoute<void>(builder: (BuildContext _) => page),
        );
      },
      style: OutlinedButton.styleFrom(
        foregroundColor: target.color,
        padding: const EdgeInsets.symmetric(vertical: 12),
      ),
      child: Text(
        forward ? '다음: ${target.name} →' : '← 이전: ${target.name}',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}

/// 순서 맞추기 게임을 여는 버튼 (era가 null이면 모든 시대)
Widget _gameButton(BuildContext context, Catalog catalog, Era? era) {
  return IconButton(
    tooltip: '순서 맞추기 게임',
    icon: const Icon(Icons.extension),
    onPressed: () => Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (BuildContext _) => OrderGamePage(catalog: catalog, era: era),
      ),
    ),
  );
}

/// 세로선 위의 점 + 사건 카드
class _EventRow extends StatelessWidget {
  const _EventRow({
    required this.event,
    required this.color,
    required this.first,
    required this.last,
    required this.onTap,
  });

  final StoryEvent event;
  final Color color;
  final bool first;
  final bool last;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          SizedBox(
            width: 36,
            child: Stack(
              alignment: Alignment.topCenter,
              children: <Widget>[
                Positioned(
                  top: first ? 22 : 0,
                  bottom: last ? null : 0,
                  height: last ? 22 : null,
                  child: Container(width: 2, color: color.withAlpha(90)),
                ),
                Positioned(
                  top: 16,
                  child: Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      color: event.dateText != null ? color : Colors.white,
                      border: Border.all(color: color, width: 2),
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(right: 12, top: 4, bottom: 4),
              child: Material(
                color: Color.alphaBlend(color.withAlpha(18), Colors.white),
                borderRadius: BorderRadius.circular(6),
                child: InkWell(
                  borderRadius: BorderRadius.circular(6),
                  onTap: onTap,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            Expanded(
                              child: Text(
                                event.title,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            if (!event.hasBiblical)
                              const _Tag('성경 밖 역사', Colors.black54),
                          ],
                        ),
                        if (event.dateText != null) ...<Widget>[
                          const SizedBox(height: 2),
                          Text(
                            event.dateText!,
                            style: TextStyle(
                              fontSize: 13,
                              color: color,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                        if (event.refs.isNotEmpty) ...<Widget>[
                          const SizedBox(height: 2),
                          Text(
                            event.refs.length == 1
                                ? event.refs.first
                                : '${event.refs.first} 외 ${event.refs.length - 1}곳',
                            style: const TextStyle(
                              fontSize: 13,
                              color: Colors.black54,
                            ),
                          ),
                        ],
                        const SizedBox(height: 4),
                        Text(
                          event.summary,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 14, height: 1.4),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag(this.text, this.color);
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        border: Border.all(color: color.withAlpha(120)),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(text, style: TextStyle(fontSize: 12, color: color)),
    );
  }
}

/// 사건을 누르면 아래에서 올라오는 설명 카드
void showEventSheet(BuildContext context, Catalog catalog, StoryEvent e) {
  Widget label(String text) => Padding(
    padding: const EdgeInsets.only(top: 14, bottom: 4),
    child: Text(text, style: const TextStyle(fontWeight: FontWeight.bold)),
  );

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
          children: <Widget>[
            Text(
              e.title,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            if (e.dateText != null) ...<Widget>[
              const SizedBox(height: 4),
              Text(e.dateText!, style: const TextStyle(fontSize: 15)),
            ],
            if (!e.hasBiblical) ...<Widget>[
              const SizedBox(height: 4),
              const Text(
                '성경에 직접 기록되지 않은 역사입니다.',
                style: TextStyle(fontSize: 14, color: Colors.black54),
              ),
            ],
            const SizedBox(height: 14),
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
            if (e.refs.isNotEmpty) ...<Widget>[
              label('본문'),
              RefLines(e.refs),
            ],
            if (e.relatedRefs.isNotEmpty) ...<Widget>[
              label('관련 본문'),
              RefLines(e.relatedRefs),
            ],
            if (e.people.isNotEmpty) ...<Widget>[
              label('인물'),
              Text(
                e.people.map(catalog.personName).join(', '),
                style: const TextStyle(fontSize: 16),
              ),
            ],
            if (e.places.isNotEmpty) ...<Widget>[
              label('장소'),
              Text(
                e.places.map(catalog.placeName).join(', '),
                style: const TextStyle(fontSize: 16),
              ),
            ],
          ],
        ),
      ),
    ),
  );
}
