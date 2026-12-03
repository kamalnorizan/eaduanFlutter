import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:geo_tag_camera/geo_tag_camera.dart';
import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';

import 'photo_picker.dart';

/// Hasil "Ambil Gambar" dengan geo tag.
sealed class GeoCaptureResult {
  const GeoCaptureResult();
}

class GeoCaptureSuccess extends GeoCaptureResult {
  const GeoCaptureSuccess(this.photo);
  final PickedPhoto photo;
}

/// Pengguna menutup kamera tanpa menyimpan gambar.
class GeoCaptureCancelled extends GeoCaptureResult {
  const GeoCaptureCancelled();
}

/// Perkhidmatan lokasi (GPS) dimatikan pada peranti.
class GeoCaptureGpsDisabled extends GeoCaptureResult {
  const GeoCaptureGpsDisabled();
}

class GeoCaptureLocationDenied extends GeoCaptureResult {
  const GeoCaptureLocationDenied({required this.permanently});

  /// `true` = ditolak kekal; hanya boleh dibuka melalui Tetapan aplikasi.
  final bool permanently;
}

class GeoCaptureCameraDenied extends GeoCaptureResult {
  const GeoCaptureCameraDenied({required this.permanently});
  final bool permanently;
}

class GeoCaptureFailed extends GeoCaptureResult {
  const GeoCaptureFailed();
}

/// Kamera dengan geo tag. Diabstrakkan supaya borang boleh diuji.
abstract interface class GeoCamera {
  Future<GeoCaptureResult> capture(BuildContext context);
  Future<void> openLocationSettings();
  Future<void> openAppSettings();
}

/// Menggunakan `geo_tag_camera` ([CameraPage]).
///
/// Pakej itu meminta kebenaran sendiri tetapi tidak menyemak sama ada GPS
/// dihidupkan dan memaparkan ralat dalam Bahasa Inggeris. Oleh itu GPS dan
/// kebenaran disemak dahulu di sini dengan mesej Bahasa Melayu.
///
/// Output pakej ialah PNG resolusi tinggi (biasanya > 2 MB, had pelayan),
/// jadi ia ditukar ke JPEG dan dikecilkan sebelum dimasukkan ke lampiran.
class DeviceGeoCamera implements GeoCamera {
  const DeviceGeoCamera();

  static const int _maxBytes = 2 * 1024 * 1024;
  static const int _maxDimension = 1600;

  @override
  Future<GeoCaptureResult> capture(BuildContext context) async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        return const GeoCaptureGpsDisabled();
      }

      var location = await Geolocator.checkPermission();
      if (location == LocationPermission.denied) {
        location = await Geolocator.requestPermission();
      }
      if (location == LocationPermission.deniedForever) {
        return const GeoCaptureLocationDenied(permanently: true);
      }
      if (location == LocationPermission.denied ||
          location == LocationPermission.unableToDetermine) {
        return const GeoCaptureLocationDenied(permanently: false);
      }

      final camera = await Permission.camera.request();
      if (camera.isPermanentlyDenied || camera.isRestricted) {
        return const GeoCaptureCameraDenied(permanently: true);
      }
      if (!camera.isGranted) {
        return const GeoCaptureCameraDenied(permanently: false);
      }
    } on Exception {
      return const GeoCaptureFailed();
    }

    if (!context.mounted) return const GeoCaptureCancelled();
    final file = await Navigator.of(
      context,
    ).push<File>(MaterialPageRoute(builder: (_) => const CameraPage()));
    if (file == null) return const GeoCaptureCancelled();

    try {
      final bytes = await _toJpeg(file);
      if (bytes == null) return const GeoCaptureFailed();
      final name = 'geo_${DateTime.now().millisecondsSinceEpoch}.jpg';
      return GeoCaptureSuccess(PickedPhoto(bytes: bytes, name: name));
    } on Exception {
      return const GeoCaptureFailed();
    } finally {
      // Fail PNG sementara pakej (salinan galeri tidak disentuh).
      try {
        if (file.existsSync()) await file.delete();
      } on FileSystemException {
        // Abaikan: fail sementara dibersihkan oleh sistem.
      }
    }
  }

  /// JPEG maks 1600 px; kualiti diturunkan jika masih > 2 MB.
  static Future<Uint8List?> _toJpeg(File file) async {
    Uint8List? result;
    for (final quality in const [85, 70, 55]) {
      result = await FlutterImageCompress.compressWithFile(
        file.absolute.path,
        minWidth: _maxDimension,
        minHeight: _maxDimension,
        quality: quality,
        format: CompressFormat.jpeg,
      );
      if (result != null && result.length <= _maxBytes) return result;
    }
    return result;
  }

  @override
  Future<void> openLocationSettings() => Geolocator.openLocationSettings();

  @override
  Future<void> openAppSettings() => Geolocator.openAppSettings();
}
