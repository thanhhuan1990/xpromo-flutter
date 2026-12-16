import 'package:flutter/material.dart';

import 'models.dart';
import 'picker.dart';
import 'xpromo.dart';

/// Màu cho widget XPromo. Mặc định lấy theo Theme của app.
class XPromoStyle {
  const XPromoStyle({
    this.cardColor,
    this.borderColor,
    this.textColor,
    this.mutedColor,
    this.accentColor,
    this.onAccentColor,
    this.radius = 16,
  });

  final Color? cardColor;
  final Color? borderColor;
  final Color? textColor;
  final Color? mutedColor;
  final Color? accentColor;
  final Color? onAccentColor;
  final double radius;

  Color card(BuildContext c) => cardColor ?? Theme.of(c).colorScheme.surfaceContainerHighest;
  Color border(BuildContext c) => borderColor ?? Theme.of(c).dividerColor;
  Color text(BuildContext c) => textColor ?? Theme.of(c).colorScheme.onSurface;
  Color muted(BuildContext c) => mutedColor ?? Theme.of(c).colorScheme.onSurfaceVariant;
  Color accent(BuildContext c) => accentColor ?? Theme.of(c).colorScheme.primary;
  Color onAccent(BuildContext c) => onAccentColor ?? Theme.of(c).colorScheme.onPrimary;
}

/// Icon app: tải từ URL, lỗi/chưa có thì hiện emoji.
class XPromoIcon extends StatelessWidget {
  const XPromoIcon({super.key, required this.app, this.size = 44, this.background});

  final PromoApp app;
  final double size;
  final Color? background;

  @override
  Widget build(BuildContext context) {
    final emoji = Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      color: background ?? const Color(0xFFEEF0F3),
      child: Text(app.emoji, style: TextStyle(fontSize: size * 0.5)),
    );
    // Icon đóng gói sẵn trong package (không mạng vẫn đúng icon), lỗi nữa mới hiện emoji.
    final fallback = Image.asset(
      'packages/xpromo/assets/icons/${app.id}.png',
      width: size,
      height: size,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => emoji,
    );
    final url = app.icon;
    return ClipRRect(
      borderRadius: BorderRadius.circular(size * 0.24),
      child: url == null
          ? fallback
          : Image.network(
              url,
              width: size,
              height: size,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => fallback,
              loadingBuilder: (_, child, progress) => progress == null ? child : fallback,
            ),
    );
  }
}

/// Kiểu hiển thị của [MoreAppsSection].
enum XPromoLayout {
  /// Dải thẻ cuộn ngang (mặc định từ 1.2.0) – chỉ cao một hàng, hợp với màn Cài đặt.
  carousel,

  /// Danh sách dọc kiểu cũ, có nút "Xem thêm N ứng dụng".
  list,
}

/// Mục "Ứng dụng khác của chúng tôi". Mặc định ([XPromoLayout.carousel]): dải thẻ cuộn ngang tối đa [maxExpanded] app
/// (app chung nhóm chủ đề lên trước) với tiêu đề + [seeAllLabel] ›, chip lọc theo danh mục, thẻ có icon, tên, mô tả 2 dòng,
/// nút mũi tên tròn.
/// [XPromoLayout.list]: danh sách dọc như cũ – hiện sẵn nhóm 1 (app chung nhóm chủ đề, tối đa [max] app); khi [expandable]
/// có nút [moreLabel] ("%d" = số app) để xem thêm nhóm 2 (nhóm liên quan / nhóm khác / đã cài), tổng tối đa [maxExpanded].
/// Trước đây: tối đa [max] app. App chưa cài nút [installLabel] (mở Google Play),
/// app đã cài (khi [showInstalled]) nút [openLabel] (mở app). [ids] = chỉ các app này. Rỗng → không chiếm chỗ.
class MoreAppsSection extends StatefulWidget {
  const MoreAppsSection({
    super.key,
    this.placement = 'settings',
    this.title,
    this.installLabel,
    this.openLabel,
    this.max = 4,
    this.ids,
    this.showInstalled = false,
    this.style = const XPromoStyle(),
    this.titleStyle,
    this.padding = EdgeInsets.zero,
    this.expandable = true,
    this.maxExpanded = 12,
    this.moreLabel,
    this.lessLabel,
    this.layout = XPromoLayout.carousel,
    this.cardWidth = 168,
    this.showCategories = true,
    this.showSeeAll = true,
    this.seeAllLabel,
    this.allLabel,
    this.installedLabel,
    this.categoryLabels = const {},
  });

  final XPromoLayout layout;
  final double cardWidth;

  /// Carousel: hàng chip lọc theo danh mục (tự ẩn khi chỉ có 1 danh mục hoặc khi truyền [ids]).
  final bool showCategories;

  /// Carousel: nút [seeAllLabel] mở bảng danh sách đầy đủ.
  final bool showSeeAll;
  final String? seeAllLabel;
  final String? allLabel;

  /// Carousel: nhãn nhỏ trên thẻ app đã cài.
  final String? installedLabel;

  /// Carousel: đặt lại tên chip theo id danh mục (ghi đè tên trong feed). Rỗng = dùng tên trong feed theo ngôn ngữ app.
  final Map<String, String> categoryLabels;


  final bool expandable;
  final int maxExpanded;
  final String? moreLabel;
  final String? lessLabel;
  final String placement;
  /// null = chữ có sẵn theo ngôn ngữ app ([XPromoTexts]). Tương tự với các nhãn bên dưới.
  final String? title;
  final String? installLabel;
  final String? openLabel;
  final int max;
  final List<String>? ids;
  final bool showInstalled;
  final XPromoStyle style;
  final TextStyle? titleStyle;
  final EdgeInsetsGeometry padding;

  @override
  State<MoreAppsSection> createState() => _MoreAppsSectionState();
}

class _MoreAppsSectionState extends State<MoreAppsSection> {
  String get _lang => _xpromo?.currentLang() ?? 'vi';
  XPromoTexts get _t => XPromoTexts.of(_lang);
  String get _title => widget.title ?? _t.moreApps;

  List<PromoApp> _apps = const [];
  List<PromoApp> _more = const [];
  Set<String> _installed = const {};
  bool _logged = false;
  bool _expanded = false;
  bool _loggedMore = false;

  XPromo? get _xpromo => XPromo.instance;

  @override
  void initState() {
    super.initState();
    _xpromo?.feed.addListener(_load);
    _xpromo?.installTick.addListener(_load);
    _load();
  }

  @override
  void dispose() {
    _xpromo?.feed.removeListener(_load);
    _xpromo?.installTick.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    final x = _xpromo;
    if (x == null) return;
    final ids = widget.ids;
    final all = ids != null
        ? await x.targets(ids, includeInstalled: widget.showInstalled)
        : await x.candidates(includeInstalled: widget.showInstalled);
    final (first, rest) = ids != null
        ? (all.take(widget.max).toList(), all.skip(widget.max).toList())
        : XPromoPicker.splitForList(all, x.config.hostGroups, widget.max);
    if (widget.layout == XPromoLayout.carousel) {
      // Giữ đủ danh sách (cho "Xem tất cả" và chip); mỗi danh mục chỉ hiện tối đa [maxExpanded] thẻ.
      final (f, r) = ids != null ? (all, <PromoApp>[]) : XPromoPicker.splitForList(all, x.config.hostGroups, widget.maxExpanded);
      final installed = await x.installedIds();
      if (!mounted) return;
      setState(() {
        _apps = [...f, ...r];
        _more = const [];
        _installed = installed;
      });
      return;
    }
    final apps = first;
    final more = widget.expandable ? rest.take(widget.maxExpanded > first.length ? widget.maxExpanded - first.length : 0).toList() : <PromoApp>[];
    final installed = await x.installedIds();
    if (!mounted) return;
    setState(() {
      _apps = apps;
      _more = more;
      _installed = installed;
    });
    if (!_logged && apps.isNotEmpty) {
      _logged = true;
      x.onListShown(apps, widget.placement);
    }
  }

  final Set<String> _seen = {};
  String _picked = XPromoPicker.all;

  List<PromoCategory> get _cats {
    final x = _xpromo;
    if (x == null || widget.ids != null || !widget.showCategories) return const [];
    final c = XPromoPicker.categoriesOf(_apps, x.config.hostGroups, x.feed.value.categoriesOrDefault);
    return c.length >= 2 ? c : const [];
  }

  static IconData _categoryIcon(String icon) => switch (icon) {
        'grid' || XPromoPicker.all => Icons.grid_view_rounded,
        'puzzle' || 'games' => Icons.extension_rounded,
        'school' || 'education' => Icons.school_rounded,
        'settings' || 'utilities' => Icons.settings_rounded,
        'heart' || 'health' => Icons.favorite_rounded,
        _ => Icons.auto_awesome,
      };

  void _seenApps(XPromo x, List<PromoApp> apps) {
    final fresh = apps.where((a) => _seen.add(a.id)).toList();
    if (fresh.isNotEmpty) x.onItemsSeen(fresh);
  }

  // Nền là ảnh sáng cố định → chữ/thẻ dùng màu sáng cố định (kể cả theme tối) để luôn đọc rõ.
  static const Color _ink = Color(0xFF1B1B1F);
  static const Color _muted = Color(0xFF5F6368);

  Widget _carousel(BuildContext context, XPromo x) {
    final s = widget.style;
    final accent = s.accent(context);
    final cats = _cats;
    PromoCategory? category; // null = "Tất cả"
    for (final c in cats) {
      if (c.id == _picked) category = c;
    }
    final lang = x.currentLang();
    final apps = _apps.where((a) => XPromoPicker.inCategory(a, category)).take(widget.maxExpanded).toList();
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    return Padding(
      padding: widget.padding,
      child: Container(
        // Ảnh nền phủ kín khung và cắt phần dư (BoxFit.cover, cắt theo bo góc): giữ đúng tỉ lệ, không kéo giãn,
        // không chừa khoảng trống.
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          color: const Color(0xFFCFE2FB),
          image: const DecorationImage(
            image: AssetImage('packages/xpromo/assets/xpromo_bg.jpg'),
            fit: BoxFit.cover,
          ),
        ),
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.only(left: 16, right: 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      _title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: widget.titleStyle ?? const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: _ink),
                    ),
                  ),
                  if (widget.showSeeAll)
                    InkWell(
                      borderRadius: BorderRadius.circular(20),
                      onTap: () => _openSheet(context, x),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text((widget.seeAllLabel ?? _t.seeAll), style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: accent)),
                            Icon(Icons.chevron_right_rounded, size: 20, color: accent),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
            if (cats.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      for (final cat in <PromoCategory?>[null, ...cats])
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: _chip(context, x, cat, cat?.id == category?.id, accent, lang),
                        ),
                    ],
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.only(top: 14),
              child: SizedBox(
                // Các thẻ cao bằng nhau: padding + icon 64 + nút 40 + tên + 2 dòng mô tả, theo cỡ chữ hệ thống.
                height: 32 + 64 + 14 + 10 + 40 + (22 + 2 + 34) * textScale + 4,
                child: ListView.separated(
                  key: ValueKey(category?.id),
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: apps.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 12),
                  itemBuilder: (context, i) {
                    final app = apps[i];
                    if (_seen.add(app.id)) {
                      if (!_logged) {
                        _logged = true;
                        x.onListShown([app], widget.placement);
                      } else {
                        x.onItemsSeen([app]);
                      }
                    }
                    return _card(context, x, app);
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _chip(BuildContext context, XPromo x, PromoCategory? cat, bool selected, Color accent, String lang) {
    final key = cat?.id ?? XPromoPicker.all;
    final fg = selected ? widget.style.onAccent(context) : _ink;
    return Material(
      color: selected ? accent : Colors.white,
      shape: const StadiumBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: selected
            ? null
            : () {
                setState(() => _picked = key);
                x.logFilter(key, widget.placement);
              },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(_categoryIcon(cat?.icon ?? key), size: 18, color: selected ? fg : _muted),
              const SizedBox(width: 6),
              Text(
                cat == null ? (widget.allLabel ?? _t.all) : (widget.categoryLabels[key] ?? cat.nameIn(lang)),
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: fg),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _card(BuildContext context, XPromo x, PromoApp app) {
    final s = widget.style;
    final accent = s.accent(context);
    final installed = _installed.contains(app.id);
    return SizedBox(
      width: widget.cardWidth,
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => x.open(app, widget.placement),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                XPromoIcon(app: app, size: 64),
                const SizedBox(height: 14),
                Text(
                  app.nameIn(_lang),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: _ink),
                ),
                const SizedBox(height: 2),
                Text(
                  app.taglineIn(_lang),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12.5, color: _muted, height: 1.35),
                ),
                const Spacer(),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        installed ? (widget.installedLabel ?? _t.installed) : '',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w500, color: _muted),
                      ),
                    ),
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(shape: BoxShape.circle, color: accent.withAlpha(26)),
                      child: Icon(Icons.arrow_forward_rounded, size: 22, color: accent),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openSheet(BuildContext context, XPromo x) {
    _seenApps(x, _apps);
    x.logSeeAll(_apps.length, widget.placement);
    final s = widget.style;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Text(_title, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: s.text(context))),
            ),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.fromLTRB(20, 0, 12, 24),
                children: [for (final app in _apps) _row(context, x, app)],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final x = _xpromo;
    if (x == null || _apps.isEmpty) return const SizedBox.shrink();
    if (widget.layout == XPromoLayout.carousel) return _carousel(context, x);
    final s = widget.style;
    return Padding(
      padding: widget.padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_title.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(left: 2, bottom: 10),
              child: Text(
                _title,
                style: widget.titleStyle ??
                    TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: s.muted(context)),
              ),
            ),
          Container(
            decoration: BoxDecoration(
              color: s.card(context),
              borderRadius: BorderRadius.circular(s.radius),
              border: Border.all(color: s.border(context)),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
            child: Column(
              children: [
                for (final (i, app) in [..._apps, if (_expanded) ..._more].indexed) ...[
                  if (i > 0) Divider(height: 1, color: s.border(context)),
                  _row(context, x, app),
                ],
                if (_more.isNotEmpty) ...[
                  Divider(height: 1, color: s.border(context)),
                  InkWell(
                    onTap: () {
                      setState(() => _expanded = !_expanded);
                      if (_expanded && !_loggedMore) {
                        _loggedMore = true;
                        x.onListShown(_more, widget.placement);
                        x.logListExpand(_more.length, widget.placement);
                      }
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            _expanded ? (widget.lessLabel ?? _t.showLess) : (widget.moreLabel ?? _t.showMore).replaceAll('%d', '${_more.length}'),
                            style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: s.accent(context)),
                          ),
                          const SizedBox(width: 4),
                          Icon(_expanded ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down, size: 18, color: s.accent(context)),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _row(BuildContext context, XPromo x, PromoApp app) {
    final s = widget.style;
    return InkWell(
      onTap: () => x.open(app, widget.placement),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            XPromoIcon(app: app),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    app.nameIn(_lang),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: s.text(context)),
                  ),
                  if (app.taglineIn(_lang).isNotEmpty)
                    Text(
                      app.taglineIn(_lang),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12, color: s.muted(context), height: 1.3),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            TextButton(
              onPressed: () => x.open(app, widget.placement),
              style: TextButton.styleFrom(foregroundColor: s.accent(context)),
              child: Text(_installed.contains(app.id) ? (widget.openLabel ?? _t.open) : (widget.installLabel ?? _t.install)),
            ),
          ],
        ),
      ),
    );
  }
}

/// Thẻ gợi ý theo ngữ cảnh – đặt ở "điểm nghỉ", không chen vào luồng chính.
/// Tự giới hạn tần suất; nút ✕ ẩn app đó; ghi rõ là app cùng nhà phát triển.
class XPromoCard extends StatefulWidget {
  const XPromoCard({
    super.key,
    required this.placement,
    this.label,
    this.actionLabel,
    this.style = const XPromoStyle(),
    this.padding = EdgeInsets.zero,
  });

  final String placement;
  /// null = chữ có sẵn theo ngôn ngữ app ([XPromoTexts]).
  final String? label;
  final String? actionLabel;
  final XPromoStyle style;
  final EdgeInsetsGeometry padding;

  @override
  State<XPromoCard> createState() => _XPromoCardState();
}

class _XPromoCardState extends State<XPromoCard> {
  String get _lang => XPromo.instance?.currentLang() ?? 'vi';
  XPromoTexts get _t => XPromoTexts.of(_lang);
  PromoApp? _app;
  bool _hidden = false;

  @override
  void initState() {
    super.initState();
    XPromo.instance?.installTick.addListener(_load);
    _load();
  }

  @override
  void dispose() {
    XPromo.instance?.installTick.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    final x = XPromo.instance;
    if (x == null) return;
    final app = await x.nextCard();
    if (!mounted) return;
    // App vừa được cài (quay lại từ Google Play) → không còn trong danh sách → ẩn thẻ.
    setState(() => _app = app);
    if (app != null) x.onCardShown(app, widget.placement);
  }

  @override
  Widget build(BuildContext context) {
    final x = XPromo.instance;
    final app = _app;
    if (x == null || app == null || _hidden) return const SizedBox.shrink();
    final s = widget.style;
    return Padding(
      padding: widget.padding,
      child: Container(
        decoration: BoxDecoration(
          color: s.card(context),
          borderRadius: BorderRadius.circular(s.radius),
          border: Border.all(color: s.border(context)),
        ),
        padding: const EdgeInsets.fromLTRB(14, 4, 4, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(child: Text(widget.label ?? _t.sameDeveloper, style: TextStyle(fontSize: 11, color: s.muted(context)))),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  icon: Icon(Icons.close, size: 18, color: s.muted(context)),
                  onPressed: () {
                    setState(() => _hidden = true);
                    x.dismiss(app, widget.placement);
                  },
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.only(right: 10),
              child: Row(
                children: [
                  XPromoIcon(app: app, size: 52),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          app.nameIn(_lang),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700, color: s.text(context)),
                        ),
                        if (app.taglineIn(_lang).isNotEmpty)
                          Text(
                            app.taglineIn(_lang),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 12, color: s.muted(context), height: 1.3),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: () => x.open(app, widget.placement),
                    style: FilledButton.styleFrom(
                      backgroundColor: s.accent(context),
                      foregroundColor: s.onAccent(context),
                    ),
                    child: Text(widget.actionLabel ?? _t.view),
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
