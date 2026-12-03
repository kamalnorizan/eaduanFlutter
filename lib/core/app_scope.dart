import 'package:flutter/widgets.dart';

import '../features/auth/session_controller.dart';
import '../features/complaints/data/complaints_repository.dart';
import '../features/complaints/new_complaint/geo_camera.dart';
import '../features/complaints/new_complaint/photo_picker.dart';

/// Menyediakan [SessionController], [ComplaintsRepository] dan
/// [PhotoPicker] serta [GeoCamera] kepada pokok widget.
class AppScope extends InheritedNotifier<SessionController> {
  const AppScope({
    super.key,
    required SessionController session,
    required this.complaints,
    required this.photoPicker,
    required this.geoCamera,
    required super.child,
  }) : super(notifier: session);

  final ComplaintsRepository complaints;
  final PhotoPicker photoPicker;
  final GeoCamera geoCamera;

  /// Untuk membina UI yang bergantung pada sesi (dibina semula bila berubah).
  static SessionController watch(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;

  /// Untuk memanggil tindakan (login, logout) tanpa membina semula.
  static SessionController read(BuildContext context) =>
      context.getInheritedWidgetOfExactType<AppScope>()!.notifier!;

  static ComplaintsRepository complaintsOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<AppScope>()!.complaints;

  static GeoCamera geoCameraOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<AppScope>()!.geoCamera;

  static PhotoPicker photoPickerOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<AppScope>()!.photoPicker;
}
