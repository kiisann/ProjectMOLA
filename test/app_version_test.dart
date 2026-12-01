import 'package:flutter_test/flutter_test.dart';
import 'package:project_mola/models/app_version.dart';

void main() {
  test('membaca berbagai format versi', () {
    expect(AppVersion.tryParse('1.2.3'), const AppVersion(1, 2, 3));
    expect(AppVersion.tryParse('1.2'), const AppVersion(1, 2));
    expect(AppVersion.tryParse('2'), const AppVersion(2));
    expect(AppVersion.tryParse('1.0.0+5'), const AppVersion(1));
    expect(AppVersion.tryParse('1.4.0-beta'), const AppVersion(1, 4));
    expect(AppVersion.tryParse(''), isNull);
    expect(AppVersion.tryParse('1.x'), isNull);
    expect(AppVersion.tryParse('1.2.3.4'), isNull);
  });

  test('membandingkan angka, bukan teks', () {
    expect(const AppVersion(1, 9) < const AppVersion(1, 10), isTrue);
  });

  test('status versi terhadap batas minimum', () {
    expect(const VersionStatus(current: '1.0.0').isSupported, isTrue);
    expect(
      const VersionStatus(current: '1.0.0', minimum: '1.0.0').isSupported,
      isTrue,
    );
    expect(
      const VersionStatus(current: '1.10.0', minimum: '1.9.0').isSupported,
      isTrue,
    );
    expect(
      const VersionStatus(current: '1.0.0', minimum: '1.0.1').isSupported,
      isFalse,
    );
    // Batas yang salah format tidak boleh mengunci pengguna.
    expect(
      const VersionStatus(current: '1.0.0', minimum: 'abc').isSupported,
      isTrue,
    );
  });
}
