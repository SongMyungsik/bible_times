// 성경 본문을 대한성서공회 온라인 성경(개역개정)으로 열어 줍니다.
// 본문은 저작권이 있으므로 앱에 넣지 않고 공식 사이트로 연결만 합니다.
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

/// 성경 책 이름 → 대한성서공회 사이트의 책 코드
const Map<String, String> _bookCodes = <String, String>{
  '창세기': 'gen',
  '출애굽기': 'exo',
  '레위기': 'lev',
  '민수기': 'num',
  '신명기': 'deu',
  '여호수아': 'jos',
  '사사기': 'jdg',
  '룻기': 'rut',
  '사무엘상': '1sa',
  '사무엘하': '2sa',
  '열왕기상': '1ki',
  '열왕기하': '2ki',
  '역대상': '1ch',
  '역대하': '2ch',
  '에스라': 'ezr',
  '느헤미야': 'neh',
  '에스더': 'est',
  '욥기': 'job',
  '시편': 'psa',
  '잠언': 'pro',
  '전도서': 'ecc',
  '아가': 'sng',
  '이사야': 'isa',
  '예레미야': 'jer',
  '예레미야애가': 'lam',
  '에스겔': 'ezk',
  '다니엘': 'dan',
  '호세아': 'hos',
  '요엘': 'jol',
  '아모스': 'amo',
  '오바댜': 'oba',
  '요나': 'jnh',
  '미가': 'mic',
  '나훔': 'nam',
  '하박국': 'hab',
  '스바냐': 'zep',
  '학개': 'hag',
  '스가랴': 'zec',
  '말라기': 'mal',
  '마태복음': 'mat',
  '마가복음': 'mrk',
  '누가복음': 'luk',
  '요한복음': 'jhn',
  '사도행전': 'act',
  '로마서': 'rom',
  '고린도전서': '1co',
  '고린도후서': '2co',
  '갈라디아서': 'gal',
  '에베소서': 'eph',
  '빌립보서': 'php',
  '골로새서': 'col',
  '데살로니가전서': '1th',
  '데살로니가후서': '2th',
  '디모데전서': '1ti',
  '디모데후서': '2ti',
  '디도서': 'tit',
  '빌레몬서': 'phm',
  '히브리서': 'heb',
  '야고보서': 'jas',
  '베드로전서': '1pe',
  '베드로후서': '2pe',
  '요한1서': '1jn',
  '요한2서': '2jn',
  '요한3서': '3jn',
  '유다서': 'jud',
  '요한계시록': 'rev',
};

/// '창세기 9:1-17' 같은 본문 표시 → 그 장의 첫 절을 여는 주소 (모르면 null)
Uri? bibleUrl(String ref) {
  final int space = ref.lastIndexOf(' ');
  if (space < 0) return null;
  final String? code = _bookCodes[ref.substring(0, space)];
  if (code == null) return null;
  // 뒤쪽 '9:1-17', '9:1-10:3', '10:22' 에서 앞의 장:절만 씁니다.
  final List<String> cv = ref.substring(space + 1).split('-').first.split(':');
  final int? chap = int.tryParse(cv.first);
  final int sec = cv.length > 1 ? int.tryParse(cv[1]) ?? 1 : 1;
  if (chap == null) return null;
  return Uri.https(
    'www.bskorea.or.kr',
    '/bible/korbibReadpage.php',
    <String, String>{
      'version': 'GAE',
      'book': code,
      'chap': '$chap',
      'sec': '$sec',
    },
  );
}

Future<void> openBible(BuildContext context, String ref) async {
  final Uri? url = bibleUrl(ref);
  bool ok = false;
  if (url != null) {
    try {
      ok = await launchUrl(url, mode: LaunchMode.externalApplication);
    } catch (_) {
      ok = false;
    }
  }
  if (!ok && context.mounted) {
    ScaffoldMessenger.maybeOf(
      context,
    )?.showSnackBar(const SnackBar(content: Text('성경 사이트를 열지 못했습니다.')));
  }
}

/// 본문 목록: 각 줄 옆에 '성경 보기' 버튼이 있습니다.
class RefLines extends StatelessWidget {
  const RefLines(this.refs, {super.key});
  final List<String> refs;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        for (final String ref in refs)
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  ref,
                  style: const TextStyle(fontSize: 16, height: 1.5),
                ),
              ),
              if (bibleUrl(ref) != null)
                TextButton.icon(
                  onPressed: () => openBible(context, ref),
                  icon: const Icon(Icons.menu_book, size: 18),
                  label: const Text('성경 보기'),
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                  ),
                ),
            ],
          ),
      ],
    );
  }
}
