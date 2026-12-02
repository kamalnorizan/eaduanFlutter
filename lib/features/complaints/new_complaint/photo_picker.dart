import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';

/// Gambar yang dipilih pengguna (sebelum dimuat naik).
class PickedPhoto {
  const PickedPhoto({required this.bytes, required this.name});

  final Uint8List bytes;
  final String name;
}

/// Sumber gambar. Diabstrakkan supaya borang boleh diuji tanpa plugin.
abstract interface class PhotoPicker {
  Future<List<PickedPhoto>> pickFromGallery({required int limit});
  Future<PickedPhoto?> pickFromCamera();
}

/// Menggunakan `image_picker`. Gambar dikecilkan (maks 1600 px, kualiti 80)
/// supaya biasanya jauh di bawah had pelayan 2 MB.
class DevicePhotoPicker implements PhotoPicker {
  DevicePhotoPicker([ImagePicker? picker]) : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  static const double _maxDimension = 1600;
  static const int _quality = 80;

  @override
  Future<List<PickedPhoto>> pickFromGallery({required int limit}) async {
    if (limit < 1) return const [];
    final files = limit == 1
        ? [
            ?await _picker.pickImage(
              source: ImageSource.gallery,
              maxWidth: _maxDimension,
              maxHeight: _maxDimension,
              imageQuality: _quality,
            ),
          ]
        : await _picker.pickMultiImage(
            limit: limit,
            maxWidth: _maxDimension,
            maxHeight: _maxDimension,
            imageQuality: _quality,
          );
    return [for (final f in files) await _read(f)];
  }

  @override
  Future<PickedPhoto?> pickFromCamera() async {
    final file = await _picker.pickImage(
      source: ImageSource.camera,
      maxWidth: _maxDimension,
      maxHeight: _maxDimension,
      imageQuality: _quality,
    );
    return file == null ? null : _read(file);
  }

  static Future<PickedPhoto> _read(XFile file) async =>
      PickedPhoto(bytes: await file.readAsBytes(), name: file.name);
}
