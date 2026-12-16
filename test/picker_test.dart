import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:xpromo/xpromo.dart';

PromoApp app(String id, {List<String> groups = const [], int priority = 0, bool enabled = true, List<String> countries = const []}) =>
    PromoApp(id: id, name: id, groups: groups, priority: priority, enabled: enabled, countries: countries);

void main() {
  final feed = PromoFeed(apps: [
    app('self', groups: ['household']),
    app('lich', groups: ['spiritual'], priority: 90),
    app('water', groups: ['health', 'daily'], priority: 50),
    app('chitieu', groups: ['household', 'finance'], priority: 60),
    app('off', groups: ['household'], enabled: false),
    app('us_only', groups: ['household'], countries: ['US']),
  ]);

  test('rank: lọc và sắp theo nhóm rồi priority', () {
    final r = XPromoPicker.rank(feed, selfPackage: 'self', hostGroups: ['household', 'health', 'daily'], country: 'vn');
    expect(r.map((e) => e.id), ['water', 'chitieu', 'lich']);
  });

  test('rank: bỏ app đã cài và app đã ẩn', () {
    final r = XPromoPicker.rank(feed,
        selfPackage: 'self', hostGroups: ['household'], country: 'VN', installed: {'chitieu'}, hidden: {'water'});
    expect(r.map((e) => e.id), ['lich']);
  });

  test('rank: lọc quốc gia', () {
    final us = XPromoPicker.rank(feed, selfPackage: 'self', hostGroups: ['household'], country: 'US');
    final vn = XPromoPicker.rank(feed, selfPackage: 'self', hostGroups: ['household'], country: 'VN');
    expect(us.any((e) => e.id == 'us_only'), isTrue);
    expect(vn.any((e) => e.id == 'us_only'), isFalse);
  });

  test('pickForCard xoay vòng 3 app đầu', () {
    final ranked = [app('a'), app('b'), app('c'), app('d')];
    expect([0, 1, 2, 3].map((i) => XPromoPicker.pickForCard(ranked, i)!.id), ['a', 'b', 'c', 'a']);
    expect(XPromoPicker.pickForCard(const [], 0), isNull);
  });

  test('marketUri có UTM', () {
    expect(XPromoPicker.marketUri('com.x', 'com.self', 'settings'),
        'market://details?id=com.x&referrer=utm_source%3Dcom.self%26utm_medium%3Dxpromo%26utm_campaign%3Dsettings');
  });

  test('assets/apps.json đọc được, không trùng id', () {
    final parsed = PromoFeed.tryParse(File('assets/apps.json').readAsStringSync())!;
    expect(parsed.apps, isNotEmpty);
    expect(parsed.apps.map((e) => e.id).toSet().length, parsed.apps.length);
  });

  test('manifest có <package> cho mọi app trong apps.json', () {
    final parsed = PromoFeed.tryParse(File('assets/apps.json').readAsStringSync())!;
    final manifest = File('android/src/main/AndroidManifest.xml').readAsStringSync();
    final declared = RegExp(r'<package android:name="([^"]+)"').allMatches(manifest).map((m) => m.group(1)).toSet();
    // App chỉ có iOS (android.enabled = false) không cần <package>.
    final missing = parsed.apps.where((e) => e.android?.enabled != false).map((e) => e.id).where((id) => !declared.contains(id)).toList();
    expect(missing, isEmpty, reason: 'Thiếu <package> trong AndroidManifest.xml: $missing');
  });

  test('enabled theo nền tảng ghi đè enabled chung', () {
    final f = PromoFeed(apps: const [
      PromoApp(id: 'both', name: 'both', groups: ['games']),
      PromoApp(id: 'iosOnly', name: 'iosOnly', groups: ['games'], enabled: false,
          android: PromoPlatform(enabled: false), ios: PromoIOS(enabled: true)),
      PromoApp(id: 'androidOnly', name: 'androidOnly', groups: ['games'], ios: PromoIOS(enabled: false)),
    ]);
    List<String> ids(XPromoPlatform p) =>
        XPromoPicker.rank(f, selfPackage: 'self', hostGroups: const ['games'], platform: p).map((e) => e.id).toList();
    expect(ids(XPromoPlatform.android), ['androidOnly', 'both']);
    expect(ids(XPromoPlatform.ios), ['both', 'iosOnly']);
  });

  test('feed đóng gói: app chỉ có iOS không hiện trên Android', () {
    final parsed = PromoFeed.tryParse(File('assets/apps.json').readAsStringSync())!;
    final android = XPromoPicker.rank(parsed, selfPackage: 'self', hostGroups: const ['education'], lang: 'vi').map((e) => e.id);
    expect(android, isNot(contains('com.huanhuynh.truyencotich')));
    expect(android, contains('com.huanhuynh.tudientrung'));
    final ios = XPromoPicker.rank(parsed, selfPackage: 'self', hostGroups: const ['education'], lang: 'vi', platform: XPromoPlatform.ios).map((e) => e.id);
    expect(ios, contains('com.huanhuynh.truyencotich'));
    expect(ios, isNot(contains('com.huanhuynh.tudientrung')));
  });

  test('danh mục chip: chỉ danh mục có app, danh mục của app nguồn lên đầu', () {
    const apps = [
      PromoApp(id: 'lich', name: 'lich', groups: ['spiritual', 'daily']),
      PromoApp(id: 'covay', name: 'covay', groups: ['games', 'education']),
      PromoApp(id: 'spin', name: 'spin', groups: ['fun']),
    ];
    List<String> ids(String host) => XPromoPicker.categoriesOf(apps, [host]).map((c) => c.id).toList();
    expect(ids('games'), ['games', 'education', 'spiritual', 'utilities']);
    expect(ids('spiritual'), ['spiritual', 'games', 'education', 'utilities']);
    final games = defaultCategories.firstWhere((c) => c.id == 'games');
    expect(apps.where((a) => XPromoPicker.inCategory(a, games)).map((a) => a.id).toList(), ['covay', 'spin']);
    expect(apps.where((a) => XPromoPicker.inCategory(a, null)).length, 3);
  });

  test('danh mục lấy từ feed; thiếu thì dùng mặc định', () {
    final f = PromoFeed.tryParse('''
      {"apps":[{"id":"a","name":"A","groups":["games"]},{"id":"b","name":"B","groups":["kids"]}],
       "categories":[{"id":"kids","name":"Cho bé","groups":["kids"],"icon":"heart","i18n":{"en":{"name":"Kids"}}},
                     {"id":"play","name":"Chơi","groups":["games"]}]}
    ''')!;
    final cats = XPromoPicker.categoriesOf(f.apps, const [], f.categoriesOrDefault);
    expect(cats.map((c) => c.id).toList(), ['kids', 'play']);
    expect(cats[0].nameIn('en'), 'Kids');
    expect(cats[1].nameIn('en'), 'Chơi');
    expect(PromoFeed(apps: f.apps).categoriesOrDefault, same(defaultCategories));
  });

  test('tên/mô tả theo ngôn ngữ app; thiếu bản dịch thì dùng tiếng Anh', () {
    final f = PromoFeed.tryParse('''
      {"apps":[{"id":"a","name":"Vòng Quay","tagline":"Quay",
                "i18n":{"en":{"name":"Wheel","tagline":"Spin"},"zh":{"name":"转盘"}}}]}
    ''')!;
    final a = f.apps.single;
    expect(a.nameIn('fr'), 'Wheel');
    expect(a.nameIn('zh'), '转盘');
    expect(a.taglineIn('zh'), 'Spin');
    expect(a.nameIn('vi'), 'Vòng Quay');
    expect(XPromoTexts.of('fr'), same(XPromoTexts.en));
    expect(XPromoTexts.of('vi').seeAll, 'Xem tất cả');
  });

  test('includeInstalled giữ app đã cài (kể cả đang tắt), xếp sau', () {
    final f = PromoFeed(apps: const [
      PromoApp(id: 'a', name: 'a', groups: ['spiritual'], priority: 10),
      PromoApp(id: 'b', name: 'b', groups: ['spiritual'], priority: 90),
      PromoApp(id: 'off', name: 'off', groups: ['spiritual'], enabled: false),
    ]);
    final r = XPromoPicker.rank(f, selfPackage: 'self', hostGroups: const ['spiritual'], installed: const {'b', 'off'}, includeInstalled: true);
    expect(r.map((e) => e.id).toList(), ['a', 'b', 'off']);
    final r2 = XPromoPicker.rank(f, selfPackage: 'self', hostGroups: const ['spiritual'], installed: const {'b', 'off'});
    expect(r2.map((e) => e.id).toList(), ['a']);
  });
  test('nhóm liên quan xếp trước nhóm không liên quan', () {
    final f = PromoFeed(apps: const [
      PromoApp(id: 'game', name: 'game', groups: ['games', 'fun'], priority: 99),
      PromoApp(id: 'lich', name: 'lich', groups: ['spiritual', 'daily'], priority: 10),
      PromoApp(id: 'dict', name: 'dict', groups: ['education', 'daily'], priority: 50),
    ]);
    expect(XPromoPicker.rank(f, selfPackage: 'self', hostGroups: const ['spiritual']).map((e) => e.id).toList(), ['lich', 'dict', 'game']);
    expect(XPromoPicker.rank(f, selfPackage: 'self', hostGroups: const ['games', 'fun']).map((e) => e.id).toList(), ['game', 'dict', 'lich']);
  });

  test('lọc theo ngôn ngữ (chỉ app chưa cài)', () {
    final f = PromoFeed(apps: const [
      PromoApp(id: 'vankhan', name: 'vankhan', groups: ['spiritual'], languages: ['vi']),
      PromoApp(id: 'covay', name: 'covay', groups: ['games'], languages: ['vi', 'en']),
      PromoApp(id: 'wheel', name: 'wheel', groups: ['fun']),
    ]);
    expect(XPromoPicker.rank(f, selfPackage: 'self', hostGroups: const ['games'], lang: 'en').map((e) => e.id).toList(), ['covay', 'wheel']);
    expect(XPromoPicker.rank(f, selfPackage: 'self', hostGroups: const ['games'], lang: 'vi').length, 3);
    expect(XPromoPicker.rank(f, selfPackage: 'self', hostGroups: const ['games'], lang: 'en', installed: const {'vankhan'}, includeInstalled: true)
        .any((e) => e.id == 'vankhan'), isTrue);
  });

  test('app hiện nhiều lần không ai bấm bị xếp sau', () {
    final stats = {'water': const PromoStats(views: XPromoPicker.fatigueViews)};
    final r = XPromoPicker.rank(feed, selfPackage: 'self', hostGroups: ['household', 'health', 'daily'], country: 'VN', stats: stats);
    expect(r.map((e) => e.id), ['chitieu', 'lich', 'water']);
  });

  test('pickForCard bỏ app vừa hiện', () {
    final ranked = [app('a'), app('b'), app('c')];
    expect([0, 1, 2, 3].every((i) => XPromoPicker.pickForCard(ranked, i, lastId: 'b')!.id != 'b'), isTrue);
    expect(XPromoPicker.pickForCard([app('a')], 2, lastId: 'a')!.id, 'a');
  });

  test('splitForList: nhóm 1 chung nhóm, nhóm 2 còn lại', () {
    final ranked = [app('a', groups: ['games']), app('b', groups: ['games']), app('c', groups: ['education']), app('d', groups: ['games']), app('e', groups: ['spiritual'])];
    final (first, rest) = XPromoPicker.splitForList(ranked, ['games', 'fun'], 2);
    expect(first.map((e) => e.id).toList(), ['a', 'b']);
    expect(rest.map((e) => e.id).toList(), ['c', 'd', 'e']);
    final (f2, r2) = XPromoPicker.splitForList(ranked, ['health'], 3);
    expect(f2.map((e) => e.id).toList(), ['a', 'b', 'c']);
    expect(r2.map((e) => e.id).toList(), ['d', 'e']);
  });

  test('manifest có intent MEMBER', () {
    final manifest = File('android/src/main/AndroidManifest.xml').readAsStringSync();
    expect('com.huanhuynh.xpromo.MEMBER'.allMatches(manifest).length, 2);
  });
}
