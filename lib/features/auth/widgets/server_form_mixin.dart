import 'package:flutter/material.dart';

import '../../../core/network/api_exception.dart';

/// Logik penghantaran borang yang dikongsi Log Masuk dan Daftar Akaun:
/// validasi tempatan, keadaan "Sedang Diproses", ralat 422 per medan,
/// dan mesej snackbar untuk 429 / rangkaian / pelayan.
mixin ServerFormMixin<T extends StatefulWidget> on State<T> {
  final formKey = GlobalKey<FormState>();
  final Map<String, String> _serverErrors = {};

  AutovalidateMode autovalidateMode = AutovalidateMode.disabled;
  bool submitting = false;

  /// Peta kunci ralat API -> kunci medan borang. Kunci yang tiada dalam
  /// peta dipaparkan sebagai snackbar.
  Map<String, String> get apiFieldMap;

  /// Gabungkan ralat pelayan (diutamakan) dengan validator tempatan.
  FormFieldValidator<String> validatorFor(
    String field,
    FormFieldValidator<String> local,
  ) =>
      (value) => _serverErrors[field] ?? local(value);

  /// Buang ralat pelayan sebaik pengguna mengubah medan itu.
  void clearServerError(String field) => _serverErrors.remove(field);

  Future<void> submitForm(Future<void> Function() action) async {
    if (submitting) return;
    FocusScope.of(context).unfocus();
    _serverErrors.clear();
    if (!formKey.currentState!.validate()) {
      setState(() => autovalidateMode = AutovalidateMode.onUserInteraction);
      return;
    }

    setState(() => submitting = true);
    try {
      await action();
    } on ValidationException catch (e) {
      if (mounted) _showValidationErrors(e);
    } on ApiException catch (e) {
      if (mounted) showMessage(e.message);
    } finally {
      if (mounted) setState(() => submitting = false);
    }
  }

  void showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void _showValidationErrors(ValidationException e) {
    var unmatched = e.errors.isEmpty;
    e.errors.forEach((apiKey, messages) {
      final field = apiFieldMap[apiKey];
      if (field == null || messages.isEmpty) {
        unmatched = true;
      } else {
        _serverErrors.putIfAbsent(field, () => messages.join('\n'));
      }
    });
    setState(() => autovalidateMode = AutovalidateMode.onUserInteraction);
    formKey.currentState!.validate();
    if (unmatched) showMessage(e.message);
  }
}
