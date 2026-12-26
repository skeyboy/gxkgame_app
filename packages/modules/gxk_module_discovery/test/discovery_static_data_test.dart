import 'package:flutter_test/flutter_test.dart';
import 'package:gxk_contracts/gxk_contracts.dart';
import 'package:gxk_module_discovery/src/data/discovery_static_data.dart';

void main() {
  test('recommend filter options match the web copy (22 types, 4 moods)', () {
    expect(DiscoveryStaticData.recommendTypes, hasLength(22));
    expect(DiscoveryStaticData.recommendTypes.toSet().length, 22);
    expect(DiscoveryStaticData.recommendTypes, containsAll(<String>['动作冒险', '角色扮演', 'Switch移植']));
    expect(DiscoveryStaticData.recommendMoods, <String>['轻松解压', '热血刺激', '烧脑策略', '剧情沉浸']);
  });

  test('music navigation covers all 9 categories with valid https URLs', () {
    expect(DiscoveryStaticData.musicCategories, <String>[
      '综合听歌',
      '无损下载',
      '原创社区',
      '音效素材',
      '古典轻音乐',
      '论坛',
      '歌词',
      '播客',
      '格式转换',
    ]);
    expect(
      DiscoveryStaticData.musicSites.map((MusicSite e) => e.category).toSet(),
      DiscoveryStaticData.musicCategories.toSet(),
    );
    for (final MusicSite site in DiscoveryStaticData.musicSites) {
      expect(site.name, isNotEmpty);
      expect(site.description, isNotEmpty);
      expect(Uri.tryParse(site.url), isNotNull);
      expect(site.url.startsWith('https://'), isTrue, reason: site.name);
    }
  });

  test('FAQ static assets contain the 6 documented topics', () {
    expect(DiscoveryStaticData.faqs, hasLength(6));
    expect(
      DiscoveryStaticData.faqs.map((FaqItem e) => e.category),
      containsAll(<String>['解压', '通用报错', '运行库 + DirectX', '无法运行汇总', '中文设置', 'steam_api64.dll']),
    );
    for (final FaqItem faq in DiscoveryStaticData.faqs) {
      expect(faq.question, isNotEmpty);
      expect(faq.answer, isNotEmpty);
    }
  });

  test('banner static copy matches the home carousel themes', () {
    expect(DiscoveryStaticData.banners, hasLength(4));
    final String combined = DiscoveryStaticData.banners.map((BannerItem e) => e.title).join(' ');
    expect(combined, contains('魔法'));
    expect(combined, contains('生化危机 9'));
    expect(combined, contains('剑星'));
    expect(combined, contains('地平线 6'));
    for (final BannerItem banner in DiscoveryStaticData.banners) {
      expect(banner.articleId, isNull);
      expect(banner.imageUrl, isEmpty);
    }
  });
}
