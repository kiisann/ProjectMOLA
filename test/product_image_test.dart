// Memastikan cara memuat gambar produk sesuai platform: Android/desktop tetap
// memakai SvgPicture untuk SVG, sedangkan web memakai elemen <img>.
//
// Jalankan juga di web: `flutter test --platform chrome test/product_image_test.dart`
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project_mola/views/widgets/product_image.dart';

const _svgUrl = 'https://mola.forloop.my.id/storage/products/laptop.svg';
const _pngUrl = 'https://mola.forloop.my.id/storage/products/laptop.png';

Future<void> _pump(WidgetTester tester, String? url) => tester.pumpWidget(
  MaterialApp(
    home: SizedBox.square(dimension: 120, child: ProductImage(imageUrl: url)),
  ),
);

void main() {
  testWidgets('SVG memakai SvgPicture di Android/desktop, <img> di web', (
    tester,
  ) async {
    await _pump(tester, _svgUrl);

    if (kIsWeb) {
      expect(find.byType(SvgPicture), findsNothing);
      final image = tester.widget<Image>(find.byType(Image));
      expect((image.image as NetworkImage).url, _svgUrl);
      expect(
        (image.image as NetworkImage).webHtmlElementStrategy,
        WebHtmlElementStrategy.prefer,
      );
    } else {
      expect(find.byType(SvgPicture), findsOneWidget);
      expect(find.byType(Image), findsNothing);
    }
  });

  testWidgets('gambar biasa tetap memakai Image.network', (tester) async {
    await _pump(tester, _pngUrl);

    final image = tester.widget<Image>(find.byType(Image));
    expect((image.image as NetworkImage).url, _pngUrl);
    expect(find.byType(SvgPicture), findsNothing);
  });

  testWidgets('tanpa URL menampilkan placeholder', (tester) async {
    await _pump(tester, null);

    expect(find.byIcon(Icons.image_outlined), findsOneWidget);
  });
}
