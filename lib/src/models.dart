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
  });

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
      );

  static List<String> _strings(Object? value) =>
      value is List ? value.whereType<String>().toList() : const <String>[];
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
  const PromoFeed({this.schemaVersion = 1, this.version = '', this.developer = '', this.apps = const []});

  final int schemaVersion;
  final String version;
  final String developer;
  final List<PromoApp> apps;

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
