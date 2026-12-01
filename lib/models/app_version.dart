/// Nomor versi aplikasi berformat `mayor.minor.patch`, misalnya `1.2.0`.
class AppVersion implements Comparable<AppVersion> {
  const AppVersion(this.major, [this.minor = 0, this.patch = 0]);

  /// Menerima `1.2.0`, `1.2`, atau `1.2.0+5`; nomor build dan akhiran
  /// seperti `-beta` diabaikan. Mengembalikan null bila formatnya salah.
  static AppVersion? tryParse(String value) {
    final core = value.trim().split(RegExp('[+-]')).first;
    final parts = core.split('.');
    if (core.isEmpty || parts.length > 3) return null;

    final numbers = <int>[];
    for (final part in parts) {
      final number = int.tryParse(part);
      if (number == null || number < 0) return null;
      numbers.add(number);
    }
    while (numbers.length < 3) {
      numbers.add(0);
    }
    return AppVersion(numbers[0], numbers[1], numbers[2]);
  }

  final int major;
  final int minor;
  final int patch;

  @override
  int compareTo(AppVersion other) {
    if (major != other.major) return major.compareTo(other.major);
    if (minor != other.minor) return minor.compareTo(other.minor);
    return patch.compareTo(other.patch);
  }

  bool operator <(AppVersion other) => compareTo(other) < 0;

  @override
  bool operator ==(Object other) =>
      other is AppVersion && compareTo(other) == 0;

  @override
  int get hashCode => Object.hash(major, minor, patch);

  @override
  String toString() => '$major.$minor.$patch';
}

/// Hasil pemeriksaan versi saat aplikasi dibuka.
class VersionStatus {
  const VersionStatus({required this.current, this.minimum});

  /// Versi yang terpasang, seperti tertulis di `pubspec.yaml`.
  final String current;

  /// Versi terendah yang diizinkan, atau null bila tidak dibatasi.
  final String? minimum;

  /// False bila versi terpasang lebih rendah dari [minimum].
  bool get isSupported {
    final min = minimum == null ? null : AppVersion.tryParse(minimum!);
    final installed = AppVersion.tryParse(current);
    if (min == null || installed == null) return true;
    return !(installed < min);
  }
}
