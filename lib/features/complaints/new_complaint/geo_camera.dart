import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:geo_tag_camera/geo_tag_camera.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';

import 'photo_picker.dart';

/// Hasil "Ambil Gambar" dengan geo tag.
sealed class GeoCaptureResult {
  const GeoCaptureResult();
}

class GeoCaptureSuccess extends GeoCaptureResult {
  const GeoCaptureSuccess(this.photo, {this.geoTag});
  final PickedPhoto photo;

  /// Null jika lokasi gagal diperoleh; gambar tetap boleh dilampirkan.
  final GeoTag? geoTag;
}

/// Lokasi gambar: koordinat dan alamat (jika geocoding berjaya).
///
/// `geo_tag_camera` hanya mencop lokasi sebagai piksel pada PNG (tiada
/// EXIF/metadata), jadi lokasi dibaca daripada peranti sebaik gambar
/// disimpan dengan format yang sama seperti cop gambar.
class GeoTag {
  const GeoTag({required this.latitude, required this.longitude, this.address});

  final double latitude;
  final double longitude;
  final String? address;

  /// Had pelayan bagi medan `location` (disahkan).
  static const int maxLength = 255;

  /// Format koordinat sama seperti cop gambar: 6 titik perpuluhan.
  String get coordinates =>
      '${latitude.toStringAsFixed(6)}, ${longitude.toStringAsFixed(6)}';

  /// Untuk medan Lokasi: alamat jika ada, jika tidak latitud dan longitud.
  String get locationText {
    final text = (address != null && address!.trim().isNotEmpty)
        ? address!.trim()
        : coordinates;
    return text.length <= maxLength ? text : text.substring(0, maxLength);
  }

  bool get hasAddress => address != null && address!.trim().isNotEmpty;

  /// Gabung bahagian alamat yang tidak kosong tanpa pendua, cth.
  /// `["Jalan Mawar", "Taman Melati", "Kuala Lumpur"]`.
  static String? formatAddress(Iterable<String?> parts) {
    final seen = <String>{};
    final cleaned = <String>[];
    for (final part in parts) {
      final p = part?.trim() ?? '';
      if (p.isEmpty || !seen.add(p.toLowerCase())) continue;
      cleaned.add(p);
    }
    return cleaned.isEmpty ? null : cleaned.join(', ');
  }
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
      // Lokasi dibaca serentak dengan penukaran JPEG.
      final geoTagFuture = _readGeoTag();
      final bytes = await _toJpeg(file);
      final geoTag = await geoTagFuture;
      if (bytes == null) return const GeoCaptureFailed();
      final name = 'geo_${DateTime.now().millisecondsSinceEpoch}.jpg';
      return GeoCaptureSuccess(
        PickedPhoto(bytes: bytes, name: name),
        geoTag: geoTag,
      );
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

  /// Lokasi semasa gambar diambil. Kamera pakej menjejak lokasi semasa
  /// dibuka, jadi kedudukan terakhir biasanya baharu; jika tidak, minta
  /// kedudukan semasa (had 10 saat). Pulangkan null jika gagal.
  static Future<GeoTag?> _readGeoTag() async {
    try {
      var position = await Geolocator.getLastKnownPosition();
      final stale =
          position == null ||
          DateTime.now().difference(position.timestamp) >
              const Duration(minutes: 2);
      if (stale) {
        position = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.high,
            timeLimit: Duration(seconds: 10),
          ),
        );
      }
      return GeoTag(
        latitude: position.latitude,
        longitude: position.longitude,
        address: await _reverseGeocode(position),
      );
    } on Exception {
      return null;
    }
  }

  /// Alamat daripada koordinat (memerlukan internet); null jika gagal.
  static Future<String?> _reverseGeocode(Position position) async {
    try {
      final places = await placemarkFromCoordinates(
        position.latitude,
        position.longitude,
      ).timeout(const Duration(seconds: 8));
      if (places.isEmpty) return null;
      final p = places.first;
      return GeoTag.formatAddress([
        p.street,
        p.subLocality,
        p.locality,
        p.postalCode,
        p.administrativeArea,
      ]);
    } on Exception {
      return null;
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
