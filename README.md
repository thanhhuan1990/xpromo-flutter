# xpromo-flutter

Quảng bá chéo các app của HuanHuynh cho app **Flutter** (Android). Cùng danh sách `apps.json` với thư viện Kotlin [xpromo-android](https://github.com/thanhhuan1990/xpromo-android).

- `MoreAppsSection`: mục "Ứng dụng khác của chúng tôi", tối đa 4 app chưa cài.
- `XPromoCard`: thẻ gợi ý, tự giới hạn tần suất (mặc định 3 ngày/lần), nút ✕ ẩn app đó 30 ngày.
- Danh sách tải từ `https://thanhhuan1990.github.io/xpromo/apps.json`, lưu 24 giờ; không có mạng thì dùng `assets/apps.json` trong package.
- Mở Google Play kèm UTM (`utm_medium=xpromo`).
- Phần native viết bằng **Java** (không kéo Kotlin Gradle Plugin), có sẵn `<queries>` tự gộp vào manifest app.
- Không phụ thuộc package nào ngoài Flutter. Trên iOS/web: `XPromo.init` trả `null`, widget không hiện gì.

## Dùng trong app

`pubspec.yaml`:
```yaml
dependencies:
  xpromo:
    git:
      url: https://github.com/thanhhuan1990/xpromo-flutter.git
      ref: 1.0.11
```

`main()` (sau `WidgetsFlutterBinding.ensureInitialized()`):
```dart
await XPromo.init(XPromoConfig(
  selfPackage: 'com.huanhuynh.numerology',
  hostGroups: ['spiritual'],
  languages: ['vi', 'en'],   // ngôn ngữ app có; chỉ gợi ý app đích có ngôn ngữ đang dùng
  analytics: (name, params) => FirebaseAnalytics.instance.logEvent(name: name, parameters: params),
));
XPromo.instance?.refreshIfStale();
```

UI:
```dart
const MoreAppsSection(placement: 'home')
const XPromoCard(placement: 'result_done')
```
Đổi màu qua `XPromoStyle(cardColor: ..., accentColor: ...)`.

Danh mục (chip của carousel) khai báo trong `apps.json`, mảng `categories` (tuỳ chọn, theo thứ tự hiển thị):
`{"id": "games", "name": "Giải trí", "icon": "puzzle", "groups": ["games", "fun"], "i18n": {"en": {"name": "Games"}}}`.
App thuộc danh mục khi có ít nhất một nhóm trong `groups`; chỉ danh mục có app mới hiện, danh mục của app nguồn lên đầu.
`icon`: `grid`, `puzzle`, `school`, `star`, `settings`, `heart` (lạ → ngôi sao). Feed không có `categories` → bộ mặc định
Giải trí / Học tập / Tâm linh / Tiện ích / Sức khỏe. Thêm/sửa danh mục chỉ cần sửa `apps.json` trên github.io.

## Thay đổi
- 1.2.2 – **Đa ngôn ngữ**: tên & mô tả app đọc `i18n` trong feed theo ngôn ngữ app (`XPromoConfig.currentLanguage`); các nhãn (`title`, `installLabel`, `openLabel`, `seeAllLabel`, `allLabel`, `installedLabel`, `moreLabel`, `lessLabel`, `XPromoCard.label/actionLabel`) mặc định `null` = chữ có sẵn theo ngôn ngữ (`XPromoTexts` vi/en/zh/ja); ngôn ngữ chưa có bản dịch dùng tiếng Anh. Bỏ Tiến Lên & Poker (`com.huanhuynh.danhbai`) khỏi danh sách đóng gói sẵn; icon mới cho Cờ Tỷ Phú và Truyện Cổ Tích.
- 1.2.1 – **Danh mục (chip) động theo `apps.json`**: mảng `categories` trong feed (`PromoCategory`), thiếu thì dùng `defaultCategories`. Tên chip lấy theo ngôn ngữ app (`i18n`); `categoryLabels` giờ chỉ để ghi đè (mặc định rỗng).
- 1.2.0 – **`MoreAppsSection` mặc định là carousel** (`layout: XPromoLayout.carousel`): nền ảnh `assets/xpromo_bg.jpg` (phủ kín và cắt phần dư – `BoxFit.cover`, không kéo giãn; chữ & thẻ luôn màu sáng); tiêu đề + **"Xem tất cả ›"** (`seeAllLabel`, mở bảng danh sách đầy đủ, event `xpromo_see_all`); **chip lọc theo danh mục** Tất cả / Giải trí / Học tập / Tâm linh / Tiện ích / Sức khỏe (`allLabel`, `categoryLabels`, `XPromoPicker.categories`; chỉ hiện danh mục có app, danh mục của app nguồn lên đầu, ẩn khi chỉ có 1 danh mục; event `xpromo_filter`); thẻ cuộn ngang có icon 64, tên, mô tả 2 dòng, nút mũi tên tròn (`installedLabel` cho app đã cài). Lượt hiện chỉ tính khi thẻ được lướt tới. Danh sách dọc như cũ: `layout: XPromoLayout.list`.
- 1.1.1 – **Lọc theo nền tảng**: `android.enabled` / `ios.enabled` trong feed ghi đè `enabled` trên nền tảng tương ứng (`PromoApp.enabledOn`, `XPromoPicker.rank(platform: …)`). App chỉ có iOS (Truyện Cổ Tích, IQ Lab) không hiện trên Android; app chỉ có Android ghi `"ios": {"enabled": false}`. Thêm Từ Điển Trung Việt (`com.huanhuynh.tudientrung`) và Tiến Lên & Poker (`com.huanhuynh.danhbai`): `<queries>`, icon, danh sách đóng gói sẵn.
- 1.0.11 – Thêm Đèn Lồng – Lantern Queens (`com.huanhuynh.lanternqueens`, nhóm `games` + `fun`): `<queries>`, icon, danh sách đóng gói sẵn.
- 1.0.10 – Thêm Giải Cube 3x3 (`com.huanhuynh.cubesolver`, nhóm `games` + `education`): `<queries>`, icon, danh sách đóng gói sẵn.
- 1.0.9 – **Sửa lỗi lọc theo ngôn ngữ máy thay vì ngôn ngữ app**: `XPromoConfig(currentLanguage: () => Get.locale?.languageCode)` cho app tự chọn ngôn ngữ (trước đây máy để tiếng Anh, app hiển thị tiếng Việt → không gợi ý app chỉ có tiếng Việt).
- 1.0.8 – Thêm Tử Vi 2027 – Vận Hạn (`com.huanhuynh.tuvi`): `<queries>`, icon, danh sách đóng gói sẵn.
- 1.0.7 – Sửa lỗi build 1.0.6: `ui.dart` thiếu `import 'picker.dart'` (`XPromoPicker` isn't defined).
- 1.0.6 – `MoreAppsSection` có nút **"Xem thêm N ứng dụng"** (`expandable`, `maxExpanded` = 12, `moreLabel`/`lessLabel`): hiện sẵn nhóm 1 (app chung nhóm chủ đề, tối đa `max`), bấm để xem nhóm 2; event `xpromo_list_expand`; `XPromoPicker.splitForList()`.
- 1.0.5 – **sửa lỗi hiện "Cài" cho app đã cài**: đọc lại app đã cài mỗi khi app quay lại màn hình (`XPromo.installTick`); khai báo `<queries>` theo action chung `com.huanhuynh.xpromo.MEMBER` + activity `XPromoMemberActivity` để các app luôn thấy nhau (cả app phát hành sau), thêm `<package>` Cờ Tướng, Cờ Vây, Cờ Vua, Cờ Tỷ Phú, Xếp Gạch, Từ Điển. **Chọn app theo nhóm tốt hơn** (giống xpromo-android 1.0.8): nhóm liên quan, lọc theo `languages`, app hiện nhiều lần không ai bấm xếp sau, thẻ gợi ý không lặp app vừa hiện.

## Phát triển cùng app (chưa cần tag)
Trong app, tạo `pubspec_overrides.yaml` (đừng commit):
```yaml
dependency_overrides:
  xpromo:
    path: ../xpromo-flutter
```

## Thêm app mới / phát hành
1. Sửa `apps.json` trên repo `thanhhuan1990.github.io` (các app tự cập nhật ≤ 24 giờ).
2. Repo này: chép `apps.json` vào `assets/`, thêm `<package>` vào `android/src/main/AndroidManifest.xml`, chạy `flutter test`.
3. `git tag 1.0.11 && git push origin main --tags`, rồi đổi `ref` trong app.
