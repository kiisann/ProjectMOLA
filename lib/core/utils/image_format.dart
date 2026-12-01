import 'dart:typed_data';

/// Format gambar yang diterima API untuk foto profil.
///
/// Format dikenali dari byte awal file, bukan dari nama file, karena path dari
/// image picker sering tidak berekstensi (misalnya `blob:` di web atau file
/// cache di Android).
enum ImageFormat {
  jpeg('jpg', 'jpeg'),
  png('png', 'png'),
  webp('webp', 'webp');

  const ImageFormat(this.extension, this.mimeSubtype);

  final String extension;
  final String mimeSubtype;

  /// Null bila bukan JPG, PNG, atau WEBP.
  static ImageFormat? detect(Uint8List bytes) {
    bool startsWith(List<int> signature, [int offset = 0]) {
      if (bytes.length < offset + signature.length) return false;
      for (var i = 0; i < signature.length; i++) {
        if (bytes[offset + i] != signature[i]) return false;
      }
      return true;
    }

    if (startsWith(const [0xFF, 0xD8, 0xFF])) return jpeg;
    if (startsWith(const [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A])) {
      return png;
    }
    // RIFF....WEBP
    if (startsWith(const [0x52, 0x49, 0x46, 0x46]) &&
        startsWith(const [0x57, 0x45, 0x42, 0x50], 8)) {
      return webp;
    }
    return null;
  }
}
