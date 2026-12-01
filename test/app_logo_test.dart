// Tes logo yang bisa diganti: widget AppLogo dan generator layar pembuka.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:project_mola/views/widgets/app_logo.dart';

import '../tool/generate_logo.dart' show fitIntoCanvas;

/// Asset bundle yang gagal memuat logo saja, meniru file logo yang hilang
/// atau rusak. Aset lain (misalnya AssetManifest) tetap dari bundle asli.
class _MissingAssetBundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async {
    if (key == AppLogo.assetPath) throw FlutterError('Asset $key tidak ada');
    return rootBundle.load(key);
  }
}

/// Gambar polos [width] x [height] berwarna merah tidak transparan.
img.Image _solid(int width, int height) =>
    img.Image(width: width, height: height, numChannels: 4)
      ..clear(img.ColorRgba8(255, 0, 0, 255));

int _alpha(img.Image image, int x, int y) => image.getPixel(x, y).a.toInt();

void main() {
  group('AppLogo', () {
    testWidgets('memakai logo.png dan mengikuti ukuran kotak', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: Center(child: AppLogo(size: 72))),
      );

      expect(tester.getSize(find.byType(AppLogo)), const Size(72, 72));
      final image = tester.widget<Image>(find.byType(Image));
      expect(image.fit, BoxFit.contain);
      final provider = image.image as ResizeImage;
      expect(
        (provider.imageProvider as AssetImage).assetName,
        AppLogo.assetPath,
      );
    });

    testWidgets('file logo hilang tetap menampilkan logo cadangan', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: DefaultAssetBundle(
            bundle: _MissingAssetBundle(),
            child: const Center(child: AppLogo(size: 96)),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.shopping_bag_outlined), findsOneWidget);
      expect(tester.getSize(find.byType(AppLogo)), const Size(96, 96));
    });
  });

  group('generator layar pembuka', () {
    test('logo melebar dimasukkan utuh tanpa gepeng', () {
      // 300x100 (rasio 3:1) ke kanvas 384 → logo 384x128 di tengah.
      final result = fitIntoCanvas(_solid(300, 100), canvas: 384, box: 384);

      expect(result.width, 384);
      expect(result.height, 384);
      expect(_alpha(result, 192, 192), 255); // tengah terisi
      expect(_alpha(result, 0, 192), 255); // ujung kiri terisi
      expect(_alpha(result, 383, 192), 255); // ujung kanan terisi
      expect(_alpha(result, 192, 10), 0); // atas transparan
      expect(_alpha(result, 192, 373), 0); // bawah transparan
    });

    test('logo besar diperkecil ke kotak di tengah kanvas Android 12', () {
      // 2000x4000 → tinggi 384, lebar 192, di tengah kanvas 1152.
      final result = fitIntoCanvas(_solid(2000, 4000), canvas: 1152, box: 384);

      expect(result.width, 1152);
      expect(_alpha(result, 576, 576), 255); // pusat terisi
      expect(_alpha(result, 576, 384), 255); // tepi atas logo
      expect(_alpha(result, 576, 383 - 1), 0); // di atas logo kosong
      expect(_alpha(result, 576 - 96, 576), 255); // tepi kiri logo
      expect(_alpha(result, 576 - 100, 576), 0); // di kiri logo kosong
    });

    test('ikon dengan latar tidak transparan (iOS, adaptive, maskable)', () {
      final result = fitIntoCanvas(
        _solid(100, 100),
        canvas: 300,
        box: 200,
        background: 0xFF2563EB,
      );

      expect(result.numChannels, 3); // tanpa kanal transparan
      final corner = result.getPixel(0, 0);
      expect([corner.r, corner.g, corner.b], [0x25, 0x63, 0xEB]);
      final center = result.getPixel(150, 150);
      expect([center.r, center.g, center.b], [255, 0, 0]);
    });

    test('logo kecil diperbesar sampai memenuhi kotak', () {
      final result = fitIntoCanvas(_solid(20, 20), canvas: 96, box: 96);

      expect(_alpha(result, 0, 0), 255);
      expect(_alpha(result, 95, 95), 255);
    });
  });
}
