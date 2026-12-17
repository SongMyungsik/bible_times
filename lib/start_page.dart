// 앱을 열면 처음 보이는 화면
import 'package:flutter/material.dart';

import 'catalog.dart';

class StartPage extends StatelessWidget {
  const StartPage({super.key, required this.catalog, required this.onStart});

  /// 시작 화면이 보이는 동안 자료를 미리 읽어 둡니다.
  final Future<Catalog> catalog;
  final void Function(BuildContext context, Catalog catalog) onStart;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(28, 24, 28, 28),
              child: FutureBuilder<Catalog>(
                future: catalog,
                builder: (BuildContext context, AsyncSnapshot<Catalog> snap) {
                  final Catalog? c = snap.data;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      const Spacer(flex: 3),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Icon(
                          Icons.auto_stories,
                          size: 48,
                          color: scheme.primary,
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        '성경 연대기',
                        style: TextStyle(
                          fontSize: 36,
                          fontWeight: FontWeight.bold,
                          height: 1.2,
                        ),
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        '창조부터 초대교회까지\n성경의 흐름을 시대별로 살펴봅니다.',
                        style: TextStyle(
                          fontSize: 17,
                          height: 1.5,
                          color: Colors.black54,
                        ),
                      ),
                      const SizedBox(height: 36),
                      if (c != null) _EraBand(eras: c.eras),
                      if (c != null) ...<Widget>[
                        const SizedBox(height: 14),
                        Text(
                          '${c.eras.length}개 시대 · '
                          '사건 ${c.events.values.fold<int>(0, (int n, List<StoryEvent> e) => n + e.length)}개\n'
                          '인물 ${c.people.length}명 · '
                          '장소 ${c.places.length}곳',
                          style: const TextStyle(
                            fontSize: 14,
                            color: Colors.black54,
                          ),
                        ),
                      ],
                      const Spacer(flex: 4),
                      if (snap.hasError)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Text(
                            '자료를 불러오지 못했습니다.\n${snap.error}',
                            style: TextStyle(color: scheme.error),
                          ),
                        ),
                      SizedBox(
                        height: 54,
                        child: FilledButton(
                          onPressed: c == null
                              ? null
                              : () => onStart(context, c),
                          style: FilledButton.styleFrom(
                            textStyle: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: c == null && !snap.hasError
                              ? const SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.5,
                                  ),
                                )
                              : const Text('시작하기'),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 11개 시대의 색을 차례로 이은 띠
class _EraBand extends StatelessWidget {
  const _EraBand({required this.eras});
  final List<Era> eras;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: SizedBox(
            height: 12,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                for (final Era e in eras)
                  Expanded(child: ColoredBox(color: e.color)),
              ],
            ),
          ),
        ),
        const SizedBox(height: 6),
        Row(
          children: <Widget>[
            Text(
              eras.first.name,
              style: const TextStyle(fontSize: 13, color: Colors.black54),
            ),
            const Spacer(),
            Text(
              eras.last.name,
              style: const TextStyle(fontSize: 13, color: Colors.black54),
            ),
          ],
        ),
      ],
    );
  }
}
