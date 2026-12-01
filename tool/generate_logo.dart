// Membuat semua gambar logo native dari satu sumber, `assets/branding/logo.png`:
// layar pembuka Android/iOS dan ikon aplikasi Android, iOS, web, Windows,
// dan macOS.
//
// Cara mengganti logo:
//   1. Timpa `assets/branding/logo.png` dengan logo baru (PNG, bebas ukuran
//      dan rasio; disarankan minimal 1024 px dengan latar transparan).
//   2. Jalankan dari folder project:  dart run tool/generate_logo.dart
//   3. Hentikan lalu jalankan ulang aplikasi (bukan hot reload). Ikon di HP
//      kadang baru berubah setelah aplikasi di-uninstall lalu dipasang lagi.
//
// Tampilan Flutter (splash, login) membaca `logo.png` langsung, jadi tidak
// perlu langkah tambahan. Skrip ini untuk bagian yang dibuat oleh sistem
// operasi, yang tidak bisa membaca aset Flutter.
import 'dart:convert';
import 'dart:io';

import 'package:image/image.dart' as img;

/// Lokasi logo sumber, relatif terhadap folder project.
const String sourceLogo = 'assets/branding/logo.png';

/// Ukuran logo di layar pembuka, sama dengan `AppLogo` di splash Flutter.
const int logoDp = 96;

/// Warna latar (ARGB) untuk ikon yang wajib tidak transparan: adaptive icon
/// Android, ikon maskable web, dan ikon iOS. Ganti bila logo baru lebih
/// cocok dengan latar lain, misalnya 0xFF2563EB untuk biru.
const int iconBackground = 0xFFFFFFFF;

/// Memasukkan [src] ke tengah kanvas persegi berukuran [canvas] piksel.
/// Logo diperkecil atau diperbesar sampai sisi terpanjangnya sama dengan
/// [box], dengan rasio tetap (tidak gepeng dan tidak terpotong).
///
/// Tanpa [background], sisa kanvas transparan. Dengan [background] (ARGB),
/// hasilnya tidak transparan sama sekali.
img.Image fitIntoCanvas(
  img.Image src, {
  required int canvas,
  required int box,
  int? background,
}) {
  final rgba = src.convert(format: img.Format.uint8, numChannels: 4);
  final scale = box / (rgba.width > rgba.height ? rgba.width : rgba.height);
  final width = (rgba.width * scale).round().clamp(1, box);
  final height = (rgba.height * scale).round().clamp(1, box);
  final resized = img.copyResize(
    rgba,
    width: width,
    height: height,
    interpolation: scale < 1
        ? img.Interpolation.average
        : img.Interpolation.cubic,
  );

  final result = img.Image(width: canvas, height: canvas, numChannels: 4);
  if (background != null) {
    result.clear(
      img.ColorRgba8(
        (background >> 16) & 0xFF,
        (background >> 8) & 0xFF,
        background & 0xFF,
        255,
      ),
    );
  }
  img.compositeImage(
    result,
    resized,
    dstX: (canvas - width) ~/ 2,
    dstY: (canvas - height) ~/ 2,
    blend: background == null ? img.BlendMode.direct : img.BlendMode.alpha,
  );
  return background == null ? result : result.convert(numChannels: 3);
}

/// Satu file PNG yang dibuat.
typedef _Png = ({String path, int canvas, int box, int? background});

const String _androidRes = 'android/app/src/main/res';
const Map<String, double> _androidDensities = {
  'mdpi': 1,
  'hdpi': 1.5,
  'xhdpi': 2,
  'xxhdpi': 3,
  'xxxhdpi': 4,
};

List<_Png> _splashImages() => [
  // Android 7–11: logo 96dp pada layer-list (dp diskalakan sistem).
  (
    path: '$_androidRes/drawable-nodpi/splash_logo.png',
    canvas: logoDp * 4,
    box: logoDp * 4,
    background: null,
  ),
  // Android 12+: kanvas ikon 288dp yang dipotong lingkaran 192dp. Logo 96dp
  // di tengah supaya ukurannya sama dengan Android lama dan splash Flutter.
  (
    path: '$_androidRes/drawable-nodpi/splash_icon.png',
    canvas: 288 * 4,
    box: logoDp * 4,
    background: null,
  ),
  // iOS: LaunchImage ditampilkan di tengah layar dengan ukuran aslinya (pt).
  for (final scale in [1, 2, 3])
    (
      path:
          'ios/Runner/Assets.xcassets/LaunchImage.imageset/'
          'LaunchImage${scale == 1 ? '' : '@${scale}x'}.png',
      canvas: logoDp * scale,
      box: logoDp * scale,
      background: null,
    ),
];

List<_Png> _androidIcons() => [
  for (final MapEntry(key: name, value: density)
      in _androidDensities.entries) ...[
    // Android 7.0–7.1: ikon biasa 48dp.
    (
      path: '$_androidRes/mipmap-$name/ic_launcher.png',
      canvas: (48 * density).round(),
      box: (48 * density).round(),
      background: null,
    ),
    // Android 8+: lapisan depan adaptive icon. Kanvas 108dp, tetapi
    // launcher hanya menampilkan lingkaran/kotak 72dp di tengah, jadi logo
    // dibuat 60dp supaya tidak terpotong bentuk apa pun.
    (
      path: '$_androidRes/mipmap-$name/ic_launcher_foreground.png',
      canvas: (108 * density).round(),
      box: (60 * density).round(),
      background: null,
    ),
  ],
];

List<_Png> _webIcons() => [
  (path: 'web/favicon.png', canvas: 32, box: 32, background: null),
  for (final size in [192, 512]) ...[
    (
      path: 'web/icons/Icon-$size.png',
      canvas: size,
      box: size,
      background: null,
    ),
    // Ikon maskable bisa dipotong menjadi lingkaran 80% oleh browser/HP.
    (
      path: 'web/icons/Icon-maskable-$size.png',
      canvas: size,
      box: size * 2 ~/ 3,
      background: iconBackground,
    ),
  ],
];

/// Ikon iOS/macOS mengikuti daftar ukuran di `Contents.json` milik Xcode.
List<_Png> _appleIcons(
  String root,
  String iconSet, {
  required double boxRatio,
  int? background,
}) {
  final contents = File('$root/$iconSet/Contents.json');
  if (!contents.existsSync()) return [];
  final json = jsonDecode(contents.readAsStringSync()) as Map<String, dynamic>;
  final seen = <String>{};
  return [
    for (final entry in (json['images'] as List).cast<Map<String, dynamic>>())
      if (entry['filename'] case final String filename when seen.add(filename))
        () {
          final points = double.parse((entry['size'] as String).split('x')[0]);
          final scale = int.parse(
            (entry['scale'] as String).replaceAll('x', ''),
          );
          final canvas = (points * scale).round();
          return (
            path: '$iconSet/$filename',
            canvas: canvas,
            box: (canvas * boxRatio).round(),
            background: background,
          );
        }(),
  ];
}

void _writePng(String root, img.Image logo, _Png png) {
  final file = File('$root/${png.path}')..parent.createSync(recursive: true);
  file.writeAsBytesSync(
    img.encodePng(
      fitIntoCanvas(
        logo,
        canvas: png.canvas,
        box: png.box,
        background: png.background,
      ),
    ),
  );
  stdout.writeln('  ✓ ${png.path} (${png.canvas}x${png.canvas})');
}

void _writeText(String root, String path, String content) {
  File('$root/$path')
    ..parent.createSync(recursive: true)
    ..writeAsStringSync(content);
  stdout.writeln('  ✓ $path');
}

void main() {
  final root = File.fromUri(Platform.script).parent.parent.path;
  final source = File('$root/$sourceLogo');
  if (!source.existsSync()) {
    stderr.writeln('Logo tidak ditemukan: $sourceLogo');
    exit(1);
  }

  final logo = img.decodePng(source.readAsBytesSync());
  if (logo == null) {
    stderr.writeln('$sourceLogo bukan file PNG yang valid.');
    exit(1);
  }
  stdout.writeln('Logo sumber: ${logo.width}x${logo.height} px');

  stdout.writeln('\nLayar pembuka:');
  _splashImages().forEach((png) => _writePng(root, logo, png));

  stdout.writeln('\nIkon Android:');
  _androidIcons().forEach((png) => _writePng(root, logo, png));
  final hex = (iconBackground & 0xFFFFFF)
      .toRadixString(16)
      .padLeft(6, '0')
      .toUpperCase();
  _writeText(
    root,
    '$_androidRes/values/ic_launcher_background.xml',
    '<?xml version="1.0" encoding="utf-8"?>\n'
        '<!-- Dibuat oleh tool/generate_logo.dart (iconBackground). -->\n'
        '<resources>\n'
        '    <color name="ic_launcher_background">#$hex</color>\n'
        '</resources>\n',
  );
  _writeText(
    root,
    '$_androidRes/mipmap-anydpi-v26/ic_launcher.xml',
    '<?xml version="1.0" encoding="utf-8"?>\n'
        '<!-- Adaptive icon Android 8+. Dibuat oleh tool/generate_logo.dart. -->\n'
        '<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">\n'
        '    <background android:drawable="@color/ic_launcher_background" />\n'
        '    <foreground android:drawable="@mipmap/ic_launcher_foreground" />\n'
        '</adaptive-icon>\n',
  );

  stdout.writeln('\nIkon web:');
  _webIcons().forEach((png) => _writePng(root, logo, png));

  stdout.writeln('\nIkon iOS:');
  // iOS menolak ikon transparan dan memotong sudutnya sendiri.
  _appleIcons(
    root,
    'ios/Runner/Assets.xcassets/AppIcon.appiconset',
    boxRatio: 1,
    background: iconBackground,
  ).forEach((png) => _writePng(root, logo, png));

  stdout.writeln('\nIkon macOS:');
  // Ikon macOS memberi jarak transparan di sekeliling (824 dari 1024 px).
  _appleIcons(
    root,
    'macos/Runner/Assets.xcassets/AppIcon.appiconset',
    boxRatio: 824 / 1024,
  ).forEach((png) => _writePng(root, logo, png));

  stdout.writeln('\nIkon Windows:');
  const icoPath = 'windows/runner/resources/app_icon.ico';
  File('$root/$icoPath').writeAsBytesSync(
    img.IcoEncoder().encodeImages([
      for (final size in [16, 24, 32, 48, 64, 128, 256])
        fitIntoCanvas(logo, canvas: size, box: size),
    ]),
  );
  stdout.writeln('  ✓ $icoPath (16–256 px)');

  stdout.writeln('\nSelesai. Hentikan lalu jalankan ulang aplikasi.');
}
