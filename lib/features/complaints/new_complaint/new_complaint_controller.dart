import 'package:flutter/foundation.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/network/api_exception.dart';
import '../data/complaint_models.dart';
import '../data/complaints_repository.dart';
import 'photo_picker.dart';

enum UploadStatus { pending, uploading, uploaded, failed }

class SelectedImage {
  SelectedImage(this.id, this.photo);

  final int id;
  final PickedPhoto photo;
  UploadStatus status = UploadStatus.pending;
  String? error;
}

/// Aliran Hantar Aduan Baharu:
/// 1. `POST /complaints` (sekali sahaja; UUID disimpan),
/// 2. muat naik setiap gambar dengan UUID yang sama,
/// 3. jika muat naik gagal, aduan kekal dihantar dan hanya gambar yang
///    belum berjaya dicuba semula.
class NewComplaintController extends ChangeNotifier {
  NewComplaintController(this._repository);

  final ComplaintsRepository _repository;

  /// Had pelayan (disahkan): maks 3 gambar, 2 MB setiap satu,
  /// JPG/PNG/WebP.
  static const int maxImages = 3;
  static const int maxBytes = 2 * 1024 * 1024;
  static const Set<String> allowedExtensions = {'jpg', 'jpeg', 'png', 'webp'};

  final List<SelectedImage> _images = [];
  List<SelectedImage> get images => List.unmodifiable(_images);
  int _nextId = 0;

  ComplaintDetail? _created;

  /// Aduan yang telah dicipta (tidak null selepas `POST /complaints`).
  ComplaintDetail? get created => _created;

  bool _busy = false;
  bool get busy => _busy;

  ApiException? _uploadError;
  ApiException? get uploadError => _uploadError;

  int get remainingSlots => maxImages - _images.length;
  bool get canEditImages => _created == null && !_busy;
  bool get canAddImages => canEditImages && remainingSlots > 0;
  int get pendingUploads =>
      _images.where((i) => i.status != UploadStatus.uploaded).length;
  bool get hasFailedUploads => _created != null && pendingUploads > 0;

  /// Tambah gambar; pulangkan mesej bagi gambar yang ditolak.
  List<String> addPhotos(List<PickedPhoto> photos) {
    if (!canEditImages) return const [];
    final rejected = <String>[];
    for (final photo in photos) {
      final ext = photo.name.split('.').last.toLowerCase();
      if (_images.length >= maxImages) {
        rejected.add(AppStrings.imageLimitReached);
        break;
      }
      if (!allowedExtensions.contains(ext)) {
        rejected.add(AppStrings.imageInvalidType(photo.name));
      } else if (photo.bytes.length > maxBytes) {
        rejected.add(AppStrings.imageTooLarge(photo.name));
      } else {
        _images.add(SelectedImage(_nextId++, photo));
      }
    }
    notifyListeners();
    return rejected;
  }

  void removeImage(int id) {
    if (!canEditImages) return;
    _images.removeWhere((i) => i.id == id);
    notifyListeners();
  }

  /// Cipta aduan (jika belum) kemudian muat naik gambar.
  /// Ralat `POST /complaints` (cth. 422) dilontar kepada borang.
  /// Pulangkan `true` jika semua gambar berjaya dimuat naik.
  Future<bool> submit({
    required String categoryUuid,
    required String title,
    required String description,
    String? location,
  }) async {
    if (_busy) return false;
    _busy = true;
    notifyListeners();
    try {
      _created ??= await _repository.create(
        categoryUuid: categoryUuid,
        title: title,
        description: description,
        location: location,
      );
      return await _uploadPending();
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  /// Cuba semula gambar yang belum dimuat naik dengan UUID yang sama.
  Future<bool> retryUploads() async {
    if (_busy || _created == null) return false;
    _busy = true;
    notifyListeners();
    try {
      return await _uploadPending();
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  /// Satu gambar setiap permintaan supaya status setiap gambar diketahui
  /// dan Cuba Semula hanya menghantar yang belum berjaya.
  Future<bool> _uploadPending() async {
    _uploadError = null;
    final uuid = _created!.uuid;
    for (final image in _images) {
      if (image.status == UploadStatus.uploaded) continue;
      image
        ..status = UploadStatus.uploading
        ..error = null;
      notifyListeners();
      try {
        await _repository.uploadImages(uuid, [
          ImageUpload(bytes: image.photo.bytes, filename: image.photo.name),
        ]);
        image.status = UploadStatus.uploaded;
      } on ApiException catch (e) {
        image
          ..status = UploadStatus.failed
          ..error = e is ValidationException
              ? (e.errors.values.expand((m) => m).firstOrNull ?? e.message)
              : e.message;
        _uploadError = e;
        notifyListeners();
        break; // baki kekal "pending" untuk Cuba Semula
      }
      notifyListeners();
    }
    // Aduan (dan mungkin sebahagian gambar) sudah ada di pelayan.
    _repository.notifyChanged();
    return pendingUploads == 0;
  }
}
