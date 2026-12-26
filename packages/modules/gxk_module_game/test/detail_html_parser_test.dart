import 'package:flutter_test/flutter_test.dart';
import 'package:gxk_module_game/src/presentation/utils/detail_html_parser.dart';

void main() {
  test('extractHtmlImages keeps order, deduplicates and skips data URIs', () {
    const String html = '''
      <div><img src="https://cdn.example.com/a.jpg"></div>
      <img src='https://cdn.example.com/b.jpg?x=1&amp;y=2'>
      <img src="https://cdn.example.com/a.jpg">
      <img src="data:image/png;base64,AAAA">
    ''';

    expect(extractHtmlImages(html), <String>[
      'https://cdn.example.com/a.jpg',
      'https://cdn.example.com/b.jpg?x=1&y=2',
    ]);
    expect(collectDetailImages(html, coverUrl: 'https://cdn.example.com/cover.jpg'), <String>[
      'https://cdn.example.com/cover.jpg',
      'https://cdn.example.com/a.jpg',
      'https://cdn.example.com/b.jpg?x=1&y=2',
    ]);
  });

  test('parseSystemRequirements reads h2/table sections', () {
    const String html = '''
      <h2>最低配置</h2>
      <table><tr><td>操作系统</td><td>Windows 10 64-bit</td></tr>
      <tr><td>内存</td><td>16 GB RAM</td></tr></table>
      <h2>推荐配置</h2>
      <table><tr><th>显卡</th><th>RTX 2060</th></tr></table>
    ''';
    final List<GameSpecSection> sections = parseSystemRequirements(html);

    expect(sections, hasLength(2));
    expect(sections.first.title, '最低配置');
    expect(sections.first.rows.map((MapEntry<String, String> e) => e.value), <String>[
      'Windows 10 64-bit',
      '16 GB RAM',
    ]);
    expect(sections.last.title, '推荐配置');
    expect(sections.last.rows.single.key, '显卡');
  });

  test('parseSystemRequirements reads div-based spec lines and hides when absent', () {
    const String html = '''
      <div><strong>系统配置</strong></div>
      <div>最低配置:</div>
      <div>需要 64 位处理器和操作系统</div>
      <div>操作系统: Windows 10 64-bit</div>
      <div>处理器: Intel Core i5-8400</div>
      <div>推荐配置:</div>
      <div>操作系统: Windows 11 64-bit</div>
      <h2>游戏破解补丁存在一些问题, 如果无法正常启动请调整日期.</h2>
    ''';
    final List<GameSpecSection> sections = parseSystemRequirements(html);

    expect(sections, hasLength(2));
    expect(sections.first.title, '最低配置');
    expect(sections.first.rows, hasLength(2));
    expect(sections.first.rows.last.value, 'Intel Core i5-8400');
    expect(sections.last.title, '推荐配置');
    expect(sections.last.rows.single.value, 'Windows 11 64-bit');

    expect(parseSystemRequirements('<div>仅包含普通介绍文字</div>'), isEmpty);
  });
}
