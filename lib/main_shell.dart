// 시작 화면 다음에 나오는 하단 내비게이션 (홈 / 연대기 / 퀴즈 / 사용방법)
import 'package:flutter/material.dart';

import 'catalog.dart';
import 'era_page.dart';
import 'main.dart' show TimelineLoader;
import 'order_game.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key, required this.catalog});
  final Catalog catalog;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  static const int homeTab = 0;
  static const int erasTab = 1;
  static const int quizTab = 2;
  static const int helpTab = 3;

  int _index = homeTab;

  // 탭마다 따로 화면을 쌓아서, 시대 화면이나 연대표로 들어가도 하단 내비가 남습니다.
  final List<GlobalKey<NavigatorState>> _keys =
      List<GlobalKey<NavigatorState>>.generate(
        4,
        (_) => GlobalKey<NavigatorState>(),
      );

  Catalog get catalog => widget.catalog;

  /// 분열왕국은 연도로 그린 가로 연대표로 엽니다.
  /// 목록 버튼을 누르면 다른 시대와 같은 세로 사건 목록으로 바뀝니다.
  Widget? _custom(Era era) => era.id == 'divided_kingdom'
      ? TimelineLoader(
          people: catalog.people,
          listPage: () => EraPage(
            catalog: catalog,
            era: era,
            customPage: _custom,
            timeline: false,
          ),
        )
      : null;

  Widget _root(int tab) {
    switch (tab) {
      case erasTab:
        return EraListPage(catalog: catalog, customPage: _custom);
      case quizTab:
        return OrderGamePage(catalog: catalog);
      case helpTab:
        return const HelpTab();
      default:
        return HomeTab(
          catalog: catalog,
          onOpenTab: _select,
          onOpenEra: _openEra,
        );
    }
  }

  void _select(int tab) {
    if (tab == _index) {
      // 지금 탭을 다시 누르면 그 탭의 첫 화면으로 돌아갑니다.
      _keys[tab].currentState?.popUntil((Route<dynamic> r) => r.isFirst);
    } else {
      setState(() => _index = tab);
    }
  }

  /// 홈에서 시대를 누르면 연대기 탭으로 옮겨 그 시대를 엽니다.
  void _openEra(Era era) {
    setState(() => _index = erasTab);
    final NavigatorState? nav = _keys[erasTab].currentState;
    if (nav == null) return;
    nav.popUntil((Route<dynamic> r) => r.isFirst);
    EraListPage.open(nav.context, catalog, era, _custom);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (bool didPop, Object? result) {
        if (didPop) return;
        // 뒤로 가기: 탭 안의 화면 → 홈 탭 → 시작 화면 순서로 돌아갑니다.
        final NavigatorState? nav = _keys[_index].currentState;
        if (nav != null && nav.canPop()) {
          nav.pop();
        } else if (_index != homeTab) {
          setState(() => _index = homeTab);
        } else {
          Navigator.of(context).pop();
        }
      },
      child: Scaffold(
        body: IndexedStack(
          index: _index,
          children: <Widget>[
            for (int i = 0; i < 4; i++)
              Navigator(
                key: _keys[i],
                onGenerateRoute: (RouteSettings s) => MaterialPageRoute<void>(
                  settings: s,
                  builder: (BuildContext _) => _root(i),
                ),
              ),
          ],
        ),
        bottomNavigationBar: NavigationBar(
          height: 64,
          selectedIndex: _index,
          onDestinationSelected: _select,
          destinations: const <NavigationDestination>[
            NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home),
              label: '홈',
            ),
            NavigationDestination(
              icon: Icon(Icons.view_timeline_outlined),
              selectedIcon: Icon(Icons.view_timeline),
              label: '연대기',
            ),
            NavigationDestination(
              icon: Icon(Icons.extension_outlined),
              selectedIcon: Icon(Icons.extension),
              label: '퀴즈',
            ),
            NavigationDestination(
              icon: Icon(Icons.help_outline),
              selectedIcon: Icon(Icons.help),
              label: '사용방법',
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------- 홈

class HomeTab extends StatefulWidget {
  const HomeTab({
    super.key,
    required this.catalog,
    required this.onOpenTab,
    required this.onOpenEra,
  });

  final Catalog catalog;
  final void Function(int tab) onOpenTab;
  final void Function(Era era) onOpenEra;

  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> {
  late final List<StoryEvent> _all = <StoryEvent>[
    for (final Era era in widget.catalog.eras)
      ...?widget.catalog.events[era.id],
  ];
  late final Map<String, Era> _eraOf = <String, Era>{
    for (final Era era in widget.catalog.eras)
      for (final StoryEvent e
          in widget.catalog.events[era.id] ?? <StoryEvent>[])
        e.id: era,
  };

  /// 오늘의 사건: 날짜마다 바뀌고, '다른 사건'을 누르면 다음 사건으로 넘어갑니다.
  late int _pick = _todayIndex();

  int _todayIndex() {
    final DateTime now = DateTime.now();
    final int day = DateTime.utc(
      now.year,
      now.month,
      now.day,
    ).difference(DateTime.utc(2024)).inDays;
    // 이야기 순서대로가 아니라 고르게 흩어지도록 큰 수를 곱합니다.
    return _all.isEmpty ? 0 : (day * 7919) % _all.length;
  }

  @override
  Widget build(BuildContext context) {
    final Catalog c = widget.catalog;
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final int events = c.events.values.fold<int>(
      0,
      (int n, List<StoryEvent> e) => n + e.length,
    );
    return Scaffold(
      appBar: AppBar(title: const Text('홈')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: <Widget>[
          Text(
            '성경 연대기',
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.bold,
              color: scheme.primary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '천지창조부터 초대교회까지 ${c.eras.length}개 시대, 사건 $events개',
            style: const TextStyle(fontSize: 15, color: Colors.black54),
          ),
          const SizedBox(height: 16),
          if (_all.isNotEmpty) _todayCard(),
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              Expanded(
                child: _bigButton(
                  Icons.view_timeline,
                  '연대기 보기',
                  () => widget.onOpenTab(1),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _bigButton(
                  Icons.extension,
                  '퀴즈 풀기',
                  () => widget.onOpenTab(2),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          const Text(
            '시대 바로가기',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: <Widget>[
              for (final Era era in c.eras)
                ActionChip(
                  label: Text('${era.order}. ${era.name}'),
                  labelStyle: TextStyle(color: era.color, fontSize: 13),
                  backgroundColor: Color.alphaBlend(
                    era.color.withAlpha(28),
                    Colors.white,
                  ),
                  side: BorderSide(color: era.color.withAlpha(120)),
                  onPressed: () => widget.onOpenEra(era),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _todayCard() {
    final StoryEvent e = _all[_pick % _all.length];
    final Era? era = _eraOf[e.id];
    final Color color = era?.color ?? Theme.of(context).colorScheme.primary;
    return Card(
      clipBehavior: Clip.antiAlias,
      margin: EdgeInsets.zero,
      color: Color.alphaBlend(color.withAlpha(28), Colors.white),
      surfaceTintColor: Colors.transparent,
      child: InkWell(
        onTap: () => showEventSheet(context, widget.catalog, e),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Container(width: 6, color: color),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 12, 8, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Text(
                            _pick == _todayIndex() ? '오늘의 사건' : '다른 사건',
                            style: TextStyle(
                              color: color,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const Spacer(),
                          if (era != null)
                            Text(
                              era.name,
                              style: const TextStyle(
                                fontSize: 13,
                                color: Colors.black54,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        e.title,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (e.dateText != null || e.refs.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Text(
                            <String>[
                              if (e.dateText != null) e.dateText!,
                              if (e.refs.isNotEmpty) e.refs.first,
                            ].join(' · '),
                            style: const TextStyle(
                              fontSize: 13,
                              color: Colors.black54,
                            ),
                          ),
                        ),
                      const SizedBox(height: 8),
                      Text(
                        e.summary,
                        style: const TextStyle(fontSize: 15, height: 1.5),
                      ),
                      Row(
                        children: <Widget>[
                          TextButton(
                            onPressed: () =>
                                showEventSheet(context, widget.catalog, e),
                            child: const Text('자세히 보기'),
                          ),
                          const Spacer(),
                          TextButton.icon(
                            onPressed: () => setState(() => _pick += 37),
                            icon: const Icon(Icons.refresh, size: 18),
                            label: const Text('다른 사건'),
                          ),
                        ],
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
  }

  Widget _bigButton(IconData icon, String label, VoidCallback onTap) {
    return FilledButton.tonalIcon(
      onPressed: onTap,
      icon: Icon(icon),
      label: Text(label, style: const TextStyle(fontSize: 15)),
      style: FilledButton.styleFrom(
        padding: const EdgeInsets.symmetric(vertical: 16),
      ),
    );
  }
}

// ---------------------------------------------------------------- 사용방법

class HelpTab extends StatelessWidget {
  const HelpTab({super.key});

  static const List<(IconData, String, List<String>)>
  _sections = <(IconData, String, List<String>)>[
    (
      Icons.home,
      '홈',
      <String>[
        '날마다 바뀌는 "오늘의 사건"을 보여 줍니다. "다른 사건"을 누르면 다른 사건이 나옵니다.',
        '"시대 바로가기"에서 시대를 누르면 연대기 탭에서 그 시대가 바로 열립니다.',
      ],
    ),
    (
      Icons.view_timeline,
      '연대기',
      <String>[
        '천지창조부터 초대교회까지 11개 시대가 차례로 나옵니다. 시대를 누르면 그 시대의 연대표가 열립니다.',
        '연대표는 손가락 두 개로 벌리거나 오므려서 확대·축소하고, 끌어서 옮겨 볼 수 있습니다. 오른쪽 아래 버튼으로도 축소·확대·전체 보기를 할 수 있습니다.',
        '연대표 아래쪽 막대는 주요 인물이 등장하는 구간입니다. 인물 이름을 누르면 그 인물이 나오는 사건들을 볼 수 있습니다.',
        '위쪽 목록 버튼을 누르면 사건을 세로 목록으로 볼 수 있고, 다시 누르면 연대표로 돌아갑니다. 목록 맨 아래에는 이전·다음 시대로 가는 버튼이 있습니다.',
      ],
    ),
    (
      Icons.account_tree,
      '분열왕국 연대표',
      <String>[
        '분열왕국은 실제 연도에 맞춰 그린 연대표입니다. 북이스라엘과 남유다의 왕, 선지자, 주변 제국이 같은 시간축 위에 나옵니다.',
        '위쪽의 사건·선지자·북이스라엘 왕·남유다 왕·주변 제국 칩을 눌러 줄을 감추거나 보이게 하여 원하는 것만 비교할 수 있습니다.',
        '왕이나 선지자 막대를 누르면 통치 기간, 함께 활동한 선지자나 왕, 성경 본문이 나옵니다. 막대의 밝은 부분은 공동 통치나 경쟁 통치 기간입니다.',
        '확대할수록 더 자세한 사건이 나타납니다.',
      ],
    ),
    (
      Icons.article,
      '사건 설명',
      <String>[
        '어느 화면에서든 사건을 누르면 아래에서 설명 카드가 올라옵니다. 한 줄 요약, 자세한 설명, 성경 본문, 인물과 장소를 볼 수 있습니다.',
      ],
    ),
    (
      Icons.extension,
      '퀴즈 (순서 맞추기)',
      <String>[
        '섞여 있는 사건 5개를 끌어서 먼저 일어난 일이 위로 오게 놓은 뒤 "정답 확인"을 누르세요. 오른쪽 손잡이(≡)를 끌거나 카드를 길게 눌러 옮길 수 있습니다.',
        '위쪽 칩에서 모든 시대 또는 한 시대를 고를 수 있습니다. 각 시대 화면 위쪽의 퍼즐 버튼을 누르면 그 시대 문제로 시작합니다.',
        '확인한 뒤에는 사건을 눌러 설명을 볼 수 있고, 틀렸을 때는 "정답 순서 보기"로 맞는 순서를 확인할 수 있습니다.',
      ],
    ),
    (
      Icons.info_outline,
      '연대에 대하여',
      <String>[
        '연도는 학자들이 추정한 값으로, 학설에 따라 몇 년에서 수십 년까지 차이가 날 수 있습니다. 분열왕국 왕들의 연대는 주로 틸레(Thiele)의 연대를 따랐습니다.',
        '"약"이 붙은 연도와 "~ 사이"로 표시된 연도는 추정 범위가 넓은 경우입니다.',
      ],
    ),
  ];

  /// 상자마다 쓰는 색 (시대 색에서 골랐습니다)
  static const List<Color> _colors = <Color>[
    Color(0xFF4A7FB5), // 파랑
    Color(0xFF3F8F7B), // 초록
    Color(0xFF8E5B3A), // 갈색
    Color(0xFFC08A3E), // 황토
    Color(0xFF5E5A7D), // 보라
    Color(0xFFB5523B), // 붉은 갈색
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('사용방법')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: <Widget>[
          for (int i = 0; i < _sections.length; i++)
            _box(_sections[i], _colors[i % _colors.length]),
        ],
      ),
    );
  }

  Widget _box((IconData, String, List<String>) section, Color color) {
    final (IconData icon, String title, List<String> lines) = section;
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 6),
      color: Color.alphaBlend(color.withAlpha(28), Colors.white),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: color.withAlpha(70)),
      ),
      surfaceTintColor: Colors.transparent,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Icon(icon, color: color),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            for (final String line in lines)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    const Text('•  ', style: TextStyle(fontSize: 15)),
                    Expanded(
                      child: Text(
                        line,
                        style: const TextStyle(fontSize: 15, height: 1.5),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
