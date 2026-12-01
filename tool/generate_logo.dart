// Membuat gambar logo untuk layar pembuka Android dan iOS dari satu sumber,
// yaitu `assets/branding/logo.png`.
//
// Cara mengganti logo:
//   1. Timpa `assets/branding/logo.png` dengan logo baru (PNG, bebas ukuran
//      dan rasio; disarankan minimal 512 px dengan latar transparan).
//   2. Jalankan dari folder project:  dart run tool/generate_logo.dart
//   3. Jalankan ulang aplikasi (bukan hot reload).
//
// Tampilan Flutter (splash, login) membaca `logo.png` langsung, jadi tidak
// perlu langkah tambahan. Skrip ini hanya untuk layar pembuka native, yang
// tidak bisa membaca aset Flutter.
import 'dart:io';

import 'package:image/image.dart' as img;

/// Lokasi logo sumber, relatif terhadap folder project.
const String sourceLogo = 'assets/branding/logo.png';

/// Ukuran logo di layar, sama dengan `AppLogo` di splash Flutter.
const int logoDp = 96;

/// Memasukkan [src] ke tengah kanvas persegi transparan berukuran [canvas]
/// piksel. Logo diperkecil atau diperbesar sampai sisi terpanjangnya sama
/// dengan [box], dengan rasio tetap (tidak gepeng dan tidak terpotong).
img.Image fitIntoCanvas(
  img.Image src, {
  required int canvas,
  required int box,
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
  return img.compositeImage(
    result,
    resized,
    dstX: (canvas - width) ~/ 2,
    dstY: (canvas - height) ~/ 2,
    blend: img.BlendMode.direct,
  );
}

/// Gambar yang dibuat: path tujuan → (ukuran kanvas, ukuran logo) dalam px.
const Map<String, (int, int)> _outputs = {
  // Android 7–11: logo 96dp pada layer-list (dp diskalakan sistem).
  'android/app/src/main/res/drawable-nodpi/splash_logo.png': (
    logoDp * 4,
    logoDp * 4,
  ),
  // Android 12+: kanvas ikon 288dp yang dipotong lingkaran 192dp. Logo 96dp
  // di tengah supaya ukurannya sama dengan Android lama dan splash Flutter.
  'android/app/src/main/res/drawable-nodpi/splash_icon.png': (
    288 * 4,
    logoDp * 4,
  ),
  // iOS: LaunchImage ditampilkan di tengah layar dengan ukuran aslinya (pt).
  'ios/Runner/Assets.xcassets/LaunchImage.imageset/LaunchImage.png': (
    logoDp,
    logoDp,
  ),
  'ios/Runner/Assets.xcassets/LaunchImage.imageset/LaunchImage@2x.png': (
    logoDp * 2,
    logoDp * 2,
  ),
  'ios/Runner/Assets.xcassets/LaunchImage.imageset/LaunchImage@3x.png': (
    logoDp * 3,
    logoDp * 3,
  ),
};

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

  for (final MapEntry(key: path, value: (canvas, box)) in _outputs.entries) {
    final file = File('$root/$path')..parent.createSync(recursive: true);
    file.writeAsBytesSync(
      img.encodePng(fitIntoCanvas(logo, canvas: canvas, box: box)),
    );
    stdout.writeln('  ✓ $path (${canvas}x$canvas)');
  }
  stdout.writeln('Selesai. Jalankan ulang aplikasi untuk melihat hasilnya.');
}
