import 'dart:convert';

/// Một app trong danh sách quảng bá.
class PromoApp {
  const PromoApp({
    required this.id,
    required this.name,
    this.tagline = '',
    this.emoji = '📱',
    this.icon,
    this.groups = const [],
    this.countries = const [],
    this.priority = 0,
    this.enabled = true,
    this.languages = const [],
    this.ios,
    this.android,
    this.i18n = const {},
  });

  /// Bản dịch tên/mô tả theo mã ngôn ngữ (en, zh, ja…). Thiếu thì dùng name/tagline gốc (tiếng Việt).
  final Map<String, PromoText> i18n;

  /// Tên theo [lang]; thiếu bản dịch thì ngôn ngữ khác tiếng Việt dùng bản tiếng Anh, cuối cùng là [name].
  String nameIn(String lang) => localized(i18n.map((k, v) => MapEntry(k, v.name)), lang) ?? name;

  String taglineIn(String lang) => localized(i18n.map((k, v) => MapEntry(k, v.tagline)), lang) ?? tagline;

  /// Package name trên Google Play (khoá chung giữa Android và iOS).
  final String id;
  final String name;
  final String tagline;

  /// Hiện khi chưa tải được icon.
  final String emoji;

  /// URL PNG vuông (khuyến nghị 192 px).
  final String? icon;

  /// Nhóm chủ đề: spiritual, household, health, finance, daily, fun…
  final List<String> groups;

  /// Mã quốc gia ISO (VN, US…). Rỗng = mọi nơi.
  final List<String> countries;
  final int priority;
  final bool enabled;

  /// Ngôn ngữ giao diện của app đích (vi, en, zh, ja). App chưa cài chỉ được gợi ý khi app nguồn đang dùng
  /// một trong các ngôn ngữ này. Rỗng = phù hợp mọi ngôn ngữ.
  final List<String> languages;

  /// Thông tin riêng cho iOS (trường `ios` trong apps.json), có thể null.
  final PromoIOS? ios;

  /// Thông tin riêng cho Android (trường `android` trong apps.json), có thể null.
  final PromoPlatform? android;

  /// Bật trên nền tảng [p]: `enabled` của nền tảng đó (`android.enabled` / `ios.enabled`) nếu có, ngược lại `enabled`.
  /// App chỉ có iOS ghi `enabled: false` + `ios.enabled: true` + `android.enabled: false`.
  bool enabledOn(XPromoPlatform p) => (p == XPromoPlatform.ios ? ios?.enabled : android?.enabled) ?? enabled;

  bool supports(String? lang) => lang == null || languages.isEmpty || languages.contains(lang);

  /// Bundle ID trên App Store: `ios.bundleId` → bảng `knownBundleIds` → `id` (đổi ký tự lạ thành `-`).
  String get iosBundleId {
    final b = ios?.bundleId;
    if (b != null && b.isNotEmpty) return b;
    return knownBundleIds[id] ?? sanitizeIosId(id);
  }

  /// URL scheme của app trên iOS (để biết đã cài & mở app). Mặc định = bundle ID.
  String get iosScheme {
    final s = ios?.scheme;
    if (s != null && s.isNotEmpty) return s;
    return sanitizeIosId(iosBundleId);
  }

  /// Bản iOS có bundle ID khác package Android (feed có thể ghi đè bằng `ios.bundleId`). Giống xpromo-ios.
  static const Map<String, String> knownBundleIds = {
    'com.huanhuynh.spin_the_wheel': 'com.huanhuynh.spinthewheel',
    'com.huanhuynh.lanternqueens': 'com.huanhuynh.lanternpuzzle',
    'com.huanhuynh.la_ban_phong_thuy': 'com.huanhuynh.labanphongthuy',
  };

  /// Bundle ID / URL scheme chỉ có chữ, số, `.`, `-` → ký tự khác (vd `_`) đổi thành `-`.
  static String sanitizeIosId(String s) => s.replaceAll(RegExp(r'[^A-Za-z0-9.\-]'), '-');

  factory PromoApp.fromJson(Map<String, dynamic> json) => PromoApp(
        id: json['id'] as String,
        name: json['name'] as String,
        tagline: (json['tagline'] as String?) ?? '',
        emoji: (json['emoji'] as String?) ?? '📱',
        icon: json['icon'] as String?,
        groups: _strings(json['groups']),
        countries: _strings(json['countries']),
        priority: (json['priority'] as num?)?.toInt() ?? 0,
        enabled: (json['enabled'] as bool?) ?? true,
        languages: _strings(json['languages']),
        ios: PromoIOS.fromJson(json['ios']),
        android: PromoPlatform.fromJson(json['android']),
        i18n: PromoText.mapFromJson(json['i18n']),
      );

  static List<String> _strings(Object? value) =>
      value is List ? value.whereType<String>().toList() : const <String>[];
}

/// Bản dịch của [lang]; thiếu thì (với ngôn ngữ khác tiếng Việt) bản tiếng Anh; vẫn thiếu → null (dùng tiếng Việt).
String? localized(Map<String, String?> byLang, String lang) {
  String? get(String l) {
    final v = byLang[l];
    return (v != null && v.trim().isNotEmpty) ? v : null;
  }

  return get(lang) ?? (lang == 'vi' ? null : get('en'));
}

/// Tên/mô tả đã dịch của một app (`i18n.<lang>` trong apps.json).
class PromoText {
  const PromoText({this.name, this.tagline});

  final String? name;
  final String? tagline;

  static Map<String, PromoText> mapFromJson(Object? json) {
    if (json is! Map) return const {};
    return {
      for (final e in json.entries)
        if (e.key is String && e.value is Map)
          e.key as String: PromoText(
            name: (e.value as Map)['name'] is String ? (e.value as Map)['name'] as String : null,
            tagline: (e.value as Map)['tagline'] is String ? (e.value as Map)['tagline'] as String : null,
          ),
    };
  }
}

/// Chữ cố định của giao diện XPromo theo ngôn ngữ (vi, en, zh, ja; ngôn ngữ khác dùng tiếng Anh).
class XPromoTexts {
  const XPromoTexts({
    required this.moreApps,
    required this.sameDeveloper,
    required this.open,
    required this.install,
    required this.view,
    required this.showMore,
    required this.showLess,
    required this.seeAll,
    required this.all,
    required this.installed,
  });

  final String moreApps;
  final String sameDeveloper;
  final String open;
  final String install;
  final String view;

  /// `%d` = số app còn lại.
  final String showMore;
  final String showLess;
  final String seeAll;
  final String all;
  final String installed;

  static const vi = XPromoTexts(
      moreApps: 'Ứng dụng khác của chúng tôi', sameDeveloper: 'Ứng dụng cùng nhà phát triển', open: 'Mở', install: 'Cài',
      view: 'Xem', showMore: 'Xem thêm %d ứng dụng', showLess: 'Thu gọn', seeAll: 'Xem tất cả', all: 'Tất cả', installed: 'Đã cài');
  static const en = XPromoTexts(
      moreApps: 'More apps from us', sameDeveloper: 'From the same developer', open: 'Open', install: 'Get',
      view: 'View', showMore: 'See %d more apps', showLess: 'Show less', seeAll: 'See all', all: 'All', installed: 'Installed');
  static const zh = XPromoTexts(
      moreApps: '我们的其他应用', sameDeveloper: '同一开发者的应用', open: '打开', install: '安装',
      view: '查看', showMore: '查看另外 %d 个应用', showLess: '收起', seeAll: '查看全部', all: '全部', installed: '已安装');
  static const ja = XPromoTexts(
      moreApps: 'ほかのアプリ', sameDeveloper: '同じ開発者のアプリ', open: '開く', install: '入手',
      view: '見る', showMore: 'ほかのアプリをさらに %d 件見る', showLess: '閉じる', seeAll: 'すべて見る', all: 'すべて', installed: 'インストール済み');

  static XPromoTexts of(String lang) => switch (lang) { 'vi' => vi, 'zh' => zh, 'ja' => ja, _ => en };
}

/// Nền tảng đang chạy, dùng để lọc app theo `android.enabled` / `ios.enabled`.
enum XPromoPlatform { android, ios }

/// Phần riêng cho Android của một app (trường `android` trong apps.json).
class PromoPlatform {
  const PromoPlatform({this.enabled});

  /// false = không quảng bá trên Android (vd app chỉ có iOS).
  final bool? enabled;

  static PromoPlatform? fromJson(Object? json) {
    if (json is! Map) return null;
    return PromoPlatform(enabled: json['enabled'] is bool ? json['enabled'] as bool : null);
  }
}

/// Thông tin riêng cho iOS của một app (trường `ios` trong apps.json, tất cả tuỳ chọn). Bản Android bỏ qua.
class PromoIOS {
  const PromoIOS({this.bundleId, this.appStoreId, this.scheme, this.enabled});

  final String? bundleId;

  /// Mã số app trên App Store (dãy số trong link apps.apple.com/app/id…). Thiếu thì tự tra theo bundle ID.
  final String? appStoreId;
  final String? scheme;

  /// false = không quảng bá trên iOS; true = quảng bá trên iOS kể cả khi `enabled` chung là false.
  final bool? enabled;

  static PromoIOS? fromJson(Object? json) {
    if (json is! Map) return null;
    String? str(Object? v) => v is String ? v : (v is num ? v.toString() : null);
    return PromoIOS(
      bundleId: str(json['bundleId']),
      appStoreId: str(json['appStoreId']),
      scheme: str(json['scheme']),
      enabled: json['enabled'] is bool ? json['enabled'] as bool : null,
    );
  }
}

/// Số lần một app đã được hiện / được bấm trên máy này.
class PromoStats {
  const PromoStats({this.views = 0, this.clicks = 0});
  final int views;
  final int clicks;
}

/// Toàn bộ danh sách (apps.json).
class PromoFeed {
  const PromoFeed({
    this.schemaVersion = 1,
    this.version = '',
    this.developer = '',
    this.apps = const [],
    this.categories = const [],
  });

  final int schemaVersion;
  final String version;
  final String developer;
  final List<PromoApp> apps;

  /// Danh mục cho hàng chip của carousel (tuỳ chọn, theo thứ tự hiển thị). Rỗng → [defaultCategories].
  final List<PromoCategory> categories;

  /// Danh mục dùng cho chip: của feed nếu có, ngược lại bộ mặc định.
  List<PromoCategory> get categoriesOrDefault => categories.isEmpty ? defaultCategories : categories;

  factory PromoFeed.fromJson(Map<String, dynamic> json) => PromoFeed(
        schemaVersion: (json['schemaVersion'] as num?)?.toInt() ?? 1,
        version: (json['version'] as String?) ?? '',
        developer: (json['developer'] as String?) ?? '',
        apps: ((json['apps'] as List?) ?? const [])
            .whereType<Map>()
            .map((e) {
              try {
                return PromoApp.fromJson(Map<String, dynamic>.from(e));
              } catch (_) {
                return null;
              }
            })
            .whereType<PromoApp>()
            .toList(),
        categories: ((json['categories'] as List?) ?? const [])
            .whereType<Map>()
            .map((e) {
              try {
                return PromoCategory.fromJson(Map<String, dynamic>.from(e));
              } catch (_) {
                return null;
              }
            })
            .whereType<PromoCategory>()
            .toList(),
      );

  /// Trả null nếu chuỗi hỏng hoặc không có app nào.
  static PromoFeed? tryParse(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      final feed = PromoFeed.fromJson(Map<String, dynamic>.from(decoded));
      return feed.apps.isEmpty ? null : feed;
    } catch (_) {
      return null;
    }
  }
}

/// Một danh mục (chip lọc) trong feed: `{"id": "games", "name": "Giải trí", "icon": "puzzle", "groups": ["games", "fun"],
/// "i18n": {"en": {"name": "Games"}}}`. App thuộc danh mục khi có ít nhất một nhóm trong [groups].
/// [icon]: grid, puzzle, school, star, settings, heart (thiếu/lạ → star).
class PromoCategory {
  const PromoCategory({required this.id, this.name = '', this.groups = const [], this.icon, this.names = const {}});

  final String id;
  final String name;
  final List<String> groups;
  final String? icon;

  /// Tên theo ngôn ngữ (đọc từ `i18n.<lang>.name`).
  final Map<String, String> names;

  String nameIn(String lang) => localized(names, lang) ?? (name.isEmpty ? id : name);

  factory PromoCategory.fromJson(Map<String, dynamic> json) {
    final names = <String, String>{};
    final i18n = json['i18n'];
    if (i18n is Map) {
      i18n.forEach((k, v) {
        if (k is String && v is Map && v['name'] is String) names[k] = v['name'] as String;
      });
    }
    return PromoCategory(
      id: json['id'] as String,
      name: (json['name'] as String?) ?? '',
      groups: json['groups'] is List ? (json['groups'] as List).whereType<String>().toList() : const [],
      icon: json['icon'] as String?,
      names: names,
    );
  }
}

/// Danh mục mặc định khi feed chưa có `categories`.
const List<PromoCategory> defaultCategories = [
  PromoCategory(id: 'games', name: 'Giải trí', groups: ['games', 'fun'], icon: 'puzzle', names: {'en': 'Games', 'zh': '游戏', 'ja': 'ゲーム'}),
  PromoCategory(id: 'education', name: 'Học tập', groups: ['education'], icon: 'school', names: {'en': 'Learning', 'zh': '学习', 'ja': '学習'}),
  PromoCategory(id: 'spiritual', name: 'Tâm linh', groups: ['spiritual'], icon: 'star', names: {'en': 'Astrology', 'zh': '命理', 'ja': '占い'}),
  PromoCategory(
      id: 'utilities', name: 'Tiện ích', groups: ['daily', 'household', 'finance'], icon: 'settings', names: {'en': 'Utilities', 'zh': '工具', 'ja': 'ツール'}),
  PromoCategory(id: 'health', name: 'Sức khỏe', groups: ['health'], icon: 'heart', names: {'en': 'Health', 'zh': '健康', 'ja': '健康'}),
];
