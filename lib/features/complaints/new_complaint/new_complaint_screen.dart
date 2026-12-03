import 'package:flutter/material.dart';

import '../../../core/app_scope.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/submit_button.dart';
import '../../auth/widgets/auth_scaffold.dart';
import '../../auth/widgets/server_form_mixin.dart';
import '../complaint_detail_screen.dart';
import '../data/complaint_models.dart';
import '../widgets/complaint_widgets.dart';
import 'geo_camera.dart';
import 'new_complaint_controller.dart';
import 'photo_picker.dart';

/// Hantar Aduan Baharu: `POST /api/v1/complaints`, kemudian gambar melalui
/// `POST /api/v1/complaints/{uuid}/images` (medan `images[]`).
class NewComplaintScreen extends StatefulWidget {
  const NewComplaintScreen({super.key});

  @override
  State<NewComplaintScreen> createState() => _NewComplaintScreenState();
}

class _NewComplaintScreenState extends State<NewComplaintScreen>
    with ServerFormMixin<NewComplaintScreen> {
  static const _category = 'category_uuid';
  static const _title = 'title';
  static const _description = 'description';
  static const _location = 'location';

  late final NewComplaintController _controller = NewComplaintController(
    AppScope.complaintsOf(context),
  );
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _locationController = TextEditingController();
  String? _categoryUuid;

  /// Nilai terakhir yang diisi secara automatik daripada geo tag. Medan
  /// Lokasi hanya ditulis ganti jika kosong atau masih nilai ini (bukan
  /// teks yang ditaip pengguna).
  String? _autoLocation;

  List<ComplaintCategory>? _categories;
  ApiException? _categoriesError;

  @override
  Map<String, String> get apiFieldMap => const {
    'category_uuid': _category,
    'title': _title,
    'description': _description,
    'location': _location,
  };

  @override
  void initState() {
    super.initState();
    _loadCategories();
  }

  @override
  void dispose() {
    _controller.dispose();
    _titleController.dispose();
    _descriptionController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  Future<void> _loadCategories({bool refresh = false}) async {
    setState(() => _categoriesError = null);
    try {
      final categories = await AppScope.complaintsOf(
        context,
      ).categories(refresh: refresh);
      if (mounted) setState(() => _categories = categories);
    } on ApiException catch (e) {
      if (mounted) setState(() => _categoriesError = e);
    }
  }

  Future<void> _addImages() async {
    final picker = AppScope.photoPickerOf(context);
    final fromCamera = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text(AppStrings.takePhoto),
              onTap: () => Navigator.pop(context, true),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text(AppStrings.chooseFromGallery),
              onTap: () => Navigator.pop(context, false),
            ),
          ],
        ),
      ),
    );
    if (fromCamera == null || !mounted) return;
    if (fromCamera) return _captureGeoPhoto();
    try {
      final photos = await picker.pickFromGallery(
        limit: _controller.remainingSlots,
      );
      if (!mounted) return;
      _addToAttachments(photos);
    } on Exception {
      if (mounted) showMessage(AppStrings.pickerFailed);
    }
  }

  /// Pulangkan `true` jika sekurang-kurangnya satu gambar dilampirkan.
  bool _addToAttachments(List<PickedPhoto> photos) {
    final before = _controller.images.length;
    final rejected = _controller.addPhotos(photos);
    if (rejected.isNotEmpty) showMessage(rejected.join('\n'));
    return _controller.images.length > before;
  }

  /// Isi medan Lokasi daripada geo tag gambar: alamat jika ada, jika tidak
  /// latitud dan longitud. Jika lokasi gagal diperoleh, gambar kekal
  /// dilampirkan dan pengguna mengisi Lokasi secara manual.
  void _applyGeoTag(GeoTag? tag) {
    if (tag == null) {
      showMessage(AppStrings.geoLocationUnavailable);
      return;
    }
    final text = tag.locationText;
    final current = _locationController.text.trim();
    if (current.isEmpty || current == _autoLocation) {
      _setLocation(text);
      showMessage(
        tag.hasAddress
            ? AppStrings.locationFilledAddress
            : AppStrings.locationFilledCoordinates,
      );
    } else if (current != text) {
      // Jangan tulis ganti lokasi yang ditaip pengguna tanpa izin.
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: const Text(AppStrings.locationKeptManual),
            action: SnackBarAction(
              label: AppStrings.useGeoLocation,
              onPressed: () => _setLocation(text),
            ),
          ),
        );
    }
  }

  void _setLocation(String text) {
    _locationController.text = text;
    _autoLocation = text;
    clearServerError(_location);
  }

  /// Ambil Gambar dengan geo tag (geo_tag_camera).
  Future<void> _captureGeoPhoto() async {
    final camera = AppScope.geoCameraOf(context);
    final result = await camera.capture(context);
    if (!mounted) return;
    switch (result) {
      case GeoCaptureSuccess(:final photo, :final geoTag):
        if (_addToAttachments([photo])) _applyGeoTag(geoTag);
      case GeoCaptureCancelled():
        showMessage(AppStrings.captureCancelled);
      case GeoCaptureGpsDisabled():
        await _offerSettings(
          title: AppStrings.gpsDisabledTitle,
          message: AppStrings.gpsDisabledMessage,
          action: AppStrings.openLocationSettings,
          open: camera.openLocationSettings,
        );
      case GeoCaptureLocationDenied(permanently: true):
        await _offerSettings(
          title: AppStrings.locationPermissionTitle,
          message: AppStrings.locationPermissionPermanent,
          action: AppStrings.openAppSettings,
          open: camera.openAppSettings,
        );
      case GeoCaptureLocationDenied():
        showMessage(AppStrings.locationPermissionDenied);
      case GeoCaptureCameraDenied(permanently: true):
        await _offerSettings(
          title: AppStrings.cameraPermissionTitle,
          message: AppStrings.cameraPermissionPermanent,
          action: AppStrings.openAppSettings,
          open: camera.openAppSettings,
        );
      case GeoCaptureCameraDenied():
        showMessage(AppStrings.cameraPermissionDenied);
      case GeoCaptureFailed():
        showMessage(AppStrings.captureFailed);
    }
  }

  Future<void> _offerSettings({
    required String title,
    required String message,
    required String action,
    required Future<void> Function() open,
  }) async {
    final go = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text(AppStrings.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(action),
          ),
        ],
      ),
    );
    if (go == true) await open();
  }

  void _submit() => submitForm(() async {
    final done = await _controller.submit(
      categoryUuid: _categoryUuid!,
      title: _titleController.text,
      description: _descriptionController.text,
      location: _locationController.text,
    );
    if (done && mounted) _openDetail();
  });

  void _retryUploads() => submitForm(() async {
    final done = await _controller.retryUploads();
    if (done && mounted) _openDetail();
  });

  void _openDetail() {
    final created = _controller.created!;
    final messenger = ScaffoldMessenger.of(context);
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => ComplaintDetailScreen(uuid: created.uuid),
      ),
    );
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(content: Text(AppStrings.complaintCreatedSuccess)),
      );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final created = _controller.created;
        final editable = created == null && !submitting;
        return PopScope(
          canPop: !submitting,
          child: AuthScaffold(
            header: _Header(
              onBack: submitting ? null : () => Navigator.maybePop(context),
            ),
            child: Form(
              key: formKey,
              autovalidateMode: autovalidateMode,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_controller.hasFailedUploads) ...[
                    _UploadFailedBanner(
                      pending: _controller.pendingUploads,
                      total: _controller.images.length,
                      error: _controller.uploadError?.message,
                    ),
                    const SizedBox(height: 20),
                  ],
                  _CategoryField(
                    categories: _categories,
                    error: _categoriesError,
                    value: _categoryUuid,
                    enabled: editable,
                    validator: validatorFor(
                      _category,
                      (v) => v == null
                          ? AppStrings.validationCategoryRequired
                          : null,
                    ),
                    onChanged: (v) {
                      clearServerError(_category);
                      setState(() => _categoryUuid = v);
                    },
                    onRetry: () => _loadCategories(refresh: true),
                  ),
                  const SizedBox(height: 16),
                  AppTextField(
                    label: AppStrings.titleLabel,
                    hint: AppStrings.titleHint,
                    controller: _titleController,
                    enabled: editable,
                    maxLength: 255,
                    textCapitalization: TextCapitalization.sentences,
                    textInputAction: TextInputAction.next,
                    validator: validatorFor(
                      _title,
                      (v) => (v ?? '').trim().isEmpty
                          ? AppStrings.validationTitleRequired
                          : null,
                    ),
                    onChanged: (_) => clearServerError(_title),
                  ),
                  const SizedBox(height: 8),
                  AppTextField(
                    label: AppStrings.descriptionLabel,
                    hint: AppStrings.descriptionHint,
                    controller: _descriptionController,
                    enabled: editable,
                    minLines: 4,
                    maxLines: 8,
                    keyboardType: TextInputType.multiline,
                    textCapitalization: TextCapitalization.sentences,
                    validator: validatorFor(
                      _description,
                      (v) => (v ?? '').trim().isEmpty
                          ? AppStrings.validationDescriptionRequired
                          : null,
                    ),
                    onChanged: (_) => clearServerError(_description),
                  ),
                  const SizedBox(height: 16),
                  AppTextField(
                    label: AppStrings.locationLabel,
                    hint: AppStrings.locationHint,
                    controller: _locationController,
                    prefixIcon: Icons.place_outlined,
                    enabled: editable,
                    maxLength: 255,
                    textInputAction: TextInputAction.done,
                    validator: validatorFor(_location, (_) => null),
                    onChanged: (_) => clearServerError(_location),
                  ),
                  const SizedBox(height: 8),
                  _ImagesField(
                    images: _controller.images,
                    canAdd: _controller.canAddImages && !submitting,
                    canRemove: _controller.canEditImages && !submitting,
                    onAdd: _addImages,
                    onRemove: _controller.removeImage,
                  ),
                  const SizedBox(height: 28),
                  if (created == null)
                    SubmitButton(
                      label: AppStrings.submitComplaint,
                      loading: submitting,
                      onPressed: _submit,
                    )
                  else ...[
                    SubmitButton(
                      label: AppStrings.retryUpload,
                      loading: submitting,
                      onPressed: _retryUploads,
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton(
                      onPressed: submitting ? null : _openDetail,
                      child: const Text(AppStrings.viewComplaint),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.onBack});

  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AuthBackButton(onPressed: onBack),
        const SizedBox(height: 20),
        Text(
          AppStrings.submitNewComplaint,
          style: textTheme.headlineSmall?.copyWith(color: AppColors.white),
        ),
        const SizedBox(height: 6),
        Text(
          AppStrings.newComplaintSubtitle,
          style: textTheme.bodyMedium?.copyWith(
            color: AppColors.white.withValues(alpha: 0.85),
          ),
        ),
        const SizedBox(height: 8),
      ],
    );
  }
}

class _CategoryField extends StatelessWidget {
  const _CategoryField({
    required this.categories,
    required this.error,
    required this.value,
    required this.enabled,
    required this.validator,
    required this.onChanged,
    required this.onRetry,
  });

  final List<ComplaintCategory>? categories;
  final ApiException? error;
  final String? value;
  final bool enabled;
  final FormFieldValidator<String> validator;
  final ValueChanged<String?> onChanged;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final loaded = categories;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(AppStrings.categoryLabel, style: textTheme.titleSmall),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          initialValue: value,
          isExpanded: true,
          validator: validator,
          onChanged: enabled && loaded != null ? onChanged : null,
          decoration: InputDecoration(
            prefixIcon: Icon(
              categoryIcon(
                loaded?.where((c) => c.uuid == value).firstOrNull?.name,
              ),
            ),
            hintText: loaded == null && error == null
                ? AppStrings.categoriesLoading
                : AppStrings.categoryHint,
            errorMaxLines: 2,
          ),
          items: [
            for (final c in loaded ?? const <ComplaintCategory>[])
              DropdownMenuItem(
                value: c.uuid,
                child: Text(c.name, overflow: TextOverflow.ellipsis),
              ),
          ],
        ),
        if (error != null)
          Row(
            children: [
              Expanded(
                child: Text(
                  '${AppStrings.categoriesFailed} ${error!.message}',
                  style: textTheme.bodySmall?.copyWith(color: AppColors.error),
                ),
              ),
              TextButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh, size: 18),
                label: const Text(AppStrings.retry),
              ),
            ],
          ),
      ],
    );
  }
}

class _ImagesField extends StatelessWidget {
  const _ImagesField({
    required this.images,
    required this.canAdd,
    required this.canRemove,
    required this.onAdd,
    required this.onRemove,
  });

  final List<SelectedImage> images;
  final bool canAdd;
  final bool canRemove;
  final VoidCallback onAdd;
  final ValueChanged<int> onRemove;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final slots = <Widget>[
      for (final image in images)
        _ImagePreview(
          image: image,
          onRemove: canRemove ? () => onRemove(image.id) : null,
        ),
      if (images.length < NewComplaintController.maxImages)
        _AddImageSlot(onTap: canAdd ? onAdd : null),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(AppStrings.imagesLabel, style: textTheme.titleSmall),
        const SizedBox(height: 4),
        Text(AppStrings.imagesHelp, style: textTheme.bodySmall),
        const SizedBox(height: 10),
        Row(
          children: [
            for (var i = 0; i < NewComplaintController.maxImages; i++) ...[
              if (i > 0) const SizedBox(width: 10),
              Expanded(
                child: AspectRatio(
                  aspectRatio: 1,
                  child: i < slots.length ? slots[i] : const SizedBox(),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

class _AddImageSlot extends StatelessWidget {
  const _AddImageSlot({required this.onTap});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final color = onTap == null ? AppColors.textHint : AppColors.teal;
    return Material(
      color: AppColors.tealLight.withValues(alpha: onTap == null ? 0.4 : 1),
      borderRadius: BorderRadius.circular(AppTheme.radiusMd),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.add_a_photo_outlined, color: color),
            const SizedBox(height: 4),
            Text(
              AppStrings.addImage,
              style: Theme.of(
                context,
              ).textTheme.labelMedium?.copyWith(color: color),
            ),
          ],
        ),
      ),
    );
  }
}

class _ImagePreview extends StatelessWidget {
  const _ImagePreview({required this.image, required this.onRemove});

  final SelectedImage image;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final overlay = switch (image.status) {
      UploadStatus.uploading => const CircularProgressIndicator(
        strokeWidth: 2.5,
        color: AppColors.white,
      ),
      UploadStatus.uploaded => const Icon(
        Icons.check_circle,
        color: AppColors.white,
        semanticLabel: AppStrings.imageUploaded,
      ),
      UploadStatus.failed => const Icon(
        Icons.error_outline,
        color: AppColors.white,
        semanticLabel: AppStrings.imageUploadFailed,
      ),
      UploadStatus.pending => null,
    };
    final overlayColor = image.status == UploadStatus.failed
        ? AppColors.error.withValues(alpha: 0.6)
        : AppColors.navy.withValues(alpha: 0.45);

    return Stack(
      fit: StackFit.expand,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(AppTheme.radiusMd),
          child: Image.memory(
            image.photo.bytes,
            fit: BoxFit.cover,
            semanticLabel: image.photo.name,
            errorBuilder: (_, _, _) => const ColoredBox(
              color: AppColors.background,
              child: Icon(
                Icons.broken_image_outlined,
                color: AppColors.textHint,
              ),
            ),
          ),
        ),
        if (overlay != null)
          DecoratedBox(
            decoration: BoxDecoration(
              color: overlayColor,
              borderRadius: BorderRadius.circular(AppTheme.radiusMd),
            ),
            child: Center(child: overlay),
          ),
        if (onRemove != null)
          Positioned(
            top: 4,
            right: 4,
            child: IconButton.filled(
              tooltip: AppStrings.removeImage,
              onPressed: onRemove,
              iconSize: 16,
              constraints: const BoxConstraints.tightFor(width: 30, height: 30),
              padding: EdgeInsets.zero,
              style: IconButton.styleFrom(
                backgroundColor: AppColors.navy.withValues(alpha: 0.75),
                foregroundColor: AppColors.white,
              ),
              icon: const Icon(Icons.close),
            ),
          ),
      ],
    );
  }
}

class _UploadFailedBanner extends StatelessWidget {
  const _UploadFailedBanner({
    required this.pending,
    required this.total,
    required this.error,
  });

  final int pending;
  final int total;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.statusInProgressBg,
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.info_outline, color: AppColors.statusInProgress),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppStrings.complaintSubmitted,
                  style: textTheme.titleSmall?.copyWith(
                    color: AppColors.statusInProgress,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  AppStrings.uploadsPending(pending, total),
                  style: textTheme.bodySmall?.copyWith(
                    color: AppColors.textPrimary,
                  ),
                ),
                if (error != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    error!,
                    style: textTheme.bodySmall?.copyWith(
                      color: AppColors.error,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
