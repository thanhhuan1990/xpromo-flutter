import 'models.dart';

/// Chọn & sắp xếp app để quảng bá (thuần Dart → test được). Cùng quy tắc với xpromo-android.
class XPromoPicker {
  XPromoPicker._();

  /// Đã hiện từng ấy lần mà chưa lần nào được bấm → coi như người dùng không quan tâm, xếp sau.
  static const int fatigueViews = 5;

  /// Nhóm gần nhau: chung nhóm với app nguồn +2 điểm mỗi nhóm, nhóm "liên quan" +1.
  static const Map<String, Set<String>> related = {
    'spiritual': {'daily', 'household'},
    'household': {'finance', 'health', 'daily', 'spiritual'},
    'finance': {'household', 'daily'},
    'health': {'household', 'daily'},
    'daily': {'spiritual', 'household', 'finance', 'health', 'education'},
    'education': {'daily', 'games'},
    'games': {'fun', 'education'},
    'fun': {'games'},
  };

  static int groupScore(PromoApp app, List<String> hostGroups) {
    var score = 0;
    for (final g in app.groups) {
      if (hostGroups.contains(g)) {
        score += 2;
      } else if (hostGroups.any((h) => related[h]?.contains(g) ?? false)) {
        score += 1;
      }
    }
    return score;
  }

  static bool _fatigued(PromoStats? s) => s != null && s.clicks == 0 && s.views >= fatigueViews;

  /// Loại: chính app đang chạy, app user đã ẩn; app chưa cài thì loại thêm app tắt trên [platform] / không dành cho quốc gia này /
  /// không có ngôn ngữ [lang]. App đã cài: bỏ nếu `includeInstalled = false` (mặc định); ngược lại giữ
  /// (kể cả app đang tắt) và xếp sau app chưa cài – để hiện nút "Mở".
  /// Sắp: chưa cài trước → app chưa "nhàm" → điểm nhóm → priority → tên.
  static List<PromoApp> rank(
    PromoFeed feed, {
    required String selfPackage,
    required List<String> hostGroups,
    String? country,
    Set<String> installed = const {},
    Set<String> hidden = const {},
    bool includeInstalled = false,
    String? lang,
    Map<String, PromoStats> stats = const {},
    bool Function(PromoApp app)? isAvailable,
    XPromoPlatform platform = XPromoPlatform.android,
  }) {
    final c = country?.toUpperCase();
    bool countryOk(PromoApp a) => a.countries.isEmpty || (c != null && a.countries.map((e) => e.toUpperCase()).contains(c));
    final list = feed.apps.where((a) {
      if (a.id == selfPackage || hidden.contains(a.id)) return false;
      if (installed.contains(a.id)) return includeInstalled;
      return a.enabledOn(platform) && (isAvailable?.call(a) ?? true) && a.supports(lang) && countryOk(a);
    }).toList();
    list.sort((a, b) {
      final i = (installed.contains(a.id) ? 1 : 0).compareTo(installed.contains(b.id) ? 1 : 0);
      if (i != 0) return i;
      final f = (_fatigued(stats[a.id]) ? 1 : 0).compareTo(_fatigued(stats[b.id]) ? 1 : 0);
      if (f != 0) return f;
      final g = groupScore(b, hostGroups).compareTo(groupScore(a, hostGroups));
      if (g != 0) return g;
      final p = b.priority.compareTo(a.priority);
      if (p != 0) return p;
      return a.name.compareTo(b.name);
    });
    return list;
  }

  /// Mã chip "Tất cả".
  static const String all = 'all';

  /// Danh mục (chip lọc trên carousel) → các nhóm chủ đề thuộc danh mục. Một app có thể nằm ở nhiều danh mục.
  static const List<(String, Set<String>)> categories = [
    ('games', {'games', 'fun'}),
    ('education', {'education'}),
    ('spiritual', {'spiritual'}),
    ('utilities', {'daily', 'household', 'finance'}),
    ('health', {'health'}),
  ];

  static bool inCategory(PromoApp app, String category) {
    if (category == all) return true;
    for (final (key, groups) in categories) {
      if (key == category) return app.groups.any(groups.contains);
    }
    return false;
  }

  /// Các danh mục có ít nhất một app trong [apps]; danh mục của app nguồn ([hostGroups]) lên đầu.
  static List<String> categoriesOf(List<PromoApp> apps, List<String> hostGroups) {
    final present = categories.where((c) => apps.any((a) => a.groups.any(c.$2.contains))).toList();
    bool isHost((String, Set<String>) c) => hostGroups.any(c.$2.contains);
    return [...present.where(isHost), ...present.where((c) => !isHost(c))].map((c) => c.$1).toList();
  }

  /// Chia danh sách đã xếp hạng cho mục "Ứng dụng khác": nhóm 1 = app chung nhóm chủ đề với app nguồn
  /// (tối đa [max]) hiện sẵn; nhóm 2 = các app còn lại, hiện khi bấm "Xem thêm". Không có app chung nhóm
  /// thì nhóm 1 là [max] app đầu.
  static (List<PromoApp>, List<PromoApp>) splitForList(List<PromoApp> ranked, List<String> hostGroups, int max) {
    var first = ranked.where((a) => a.groups.any(hostGroups.contains)).take(max).toList();
    if (first.isEmpty) first = ranked.take(max).toList();
    final ids = first.map((a) => a.id).toSet();
    return (first, ranked.where((a) => !ids.contains(a.id)).toList());
  }

  /// Thẻ gợi ý: xoay vòng trong nhóm đầu (tối đa 3 app) theo số lần đã hiện, bỏ app vừa hiện ([lastId]) nếu còn app khác.
  static PromoApp? pickForCard(List<PromoApp> ranked, int shownCount, {String? lastId}) {
    if (ranked.isEmpty) return null;
    final top = ranked.take(3).toList();
    final others = top.where((a) => a.id != lastId).toList();
    final pool = others.isEmpty ? top : others;
    return pool[shownCount % pool.length];
  }

  /// Referrer cho Google Play (Play Console thống kê lượt cài theo nguồn UTM).
  static String playReferrer(String selfPackage, String placement) =>
      'utm_source%3D$selfPackage%26utm_medium%3Dxpromo%26utm_campaign%3D$placement';

  static String marketUri(String target, String selfPackage, String placement) =>
      'market://details?id=$target&referrer=${playReferrer(selfPackage, placement)}';

  static String webUri(String target, String selfPackage, String placement) =>
      'https://play.google.com/store/apps/details?id=$target&referrer=${playReferrer(selfPackage, placement)}';

  /// Campaign token cho App Store Connect (App Analytics → Campaigns), tối đa 40 ký tự. Giống xpromo-ios.
  static String campaignToken(String selfPackage, String placement) {
    final short = selfPackage.split('.').last;
    final t = 'xp_${short}_$placement';
    return t.length > 40 ? t.substring(0, 40) : t;
  }

  static String appStoreUri(String appStoreId, String selfPackage, String placement) =>
      'https://apps.apple.com/app/id$appStoreId?ct=${Uri.encodeQueryComponent(campaignToken(selfPackage, placement))}';
}
