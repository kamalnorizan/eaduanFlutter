import 'package:flutter/material.dart';

import '../../core/app_scope.dart';
import '../../core/constants/app_strings.dart';
import '../../core/network/api_exception.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/submit_button.dart';
import '../auth/widgets/auth_scaffold.dart';
import '../auth/widgets/server_form_mixin.dart';
import 'data/complaint_models.dart';

/// Hasil skrin kemaskini, dipulangkan kepada Butiran Aduan.
enum ComplaintEditOutcome {
  /// PATCH berjaya.
  saved,

  /// 403: status telah berubah; Butiran perlu dimuat semula.
  locked,
}

/// Kemaskini tajuk dan lokasi: `PATCH /api/v1/complaints/{uuid}`.
class EditComplaintScreen extends StatefulWidget {
  const EditComplaintScreen({super.key, required this.complaint});

  final ComplaintDetail complaint;

  @override
  State<EditComplaintScreen> createState() => _EditComplaintScreenState();
}

class _EditComplaintScreenState extends State<EditComplaintScreen>
    with ServerFormMixin<EditComplaintScreen> {
  static const _title = 'title';
  static const _location = 'location';

  late final _titleController = TextEditingController(
    text: widget.complaint.title,
  );
  late final _locationController = TextEditingController(
    text: widget.complaint.location ?? '',
  );

  @override
  Map<String, String> get apiFieldMap => const {
    'title': _title,
    'location': _location,
  };

  @override
  void dispose() {
    _titleController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  void _save() {
    final title = _titleController.text.trim();
    final location = _locationController.text.trim();
    final titleChanged = title != widget.complaint.title;
    final locationChanged = location != (widget.complaint.location ?? '');

    submitForm(() async {
      if (!titleChanged && !locationChanged) {
        showMessage(AppStrings.noChanges);
        return;
      }
      try {
        await AppScope.complaintsOf(context).update(
          widget.complaint.uuid,
          title: titleChanged ? title : null,
          updateLocation: locationChanged,
          location: location,
        );
        if (mounted) Navigator.pop(context, ComplaintEditOutcome.saved);
      } on ServerException catch (e) {
        if (e.statusCode != 403) rethrow;
        if (mounted) Navigator.pop(context, ComplaintEditOutcome.locked);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return PopScope(
      canPop: !submitting,
      child: AuthScaffold(
        header: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AuthBackButton(
              onPressed: submitting ? null : () => Navigator.maybePop(context),
            ),
            const SizedBox(height: 20),
            Text(
              AppStrings.editComplaint,
              style: textTheme.headlineSmall?.copyWith(color: AppColors.white),
            ),
            const SizedBox(height: 6),
            Text(
              AppStrings.editComplaintSubtitle,
              style: textTheme.bodyMedium?.copyWith(
                color: AppColors.white.withValues(alpha: 0.85),
              ),
            ),
            const SizedBox(height: 8),
          ],
        ),
        child: Form(
          key: formKey,
          autovalidateMode: autovalidateMode,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppTextField(
                label: AppStrings.titleLabel,
                hint: AppStrings.titleHint,
                controller: _titleController,
                enabled: !submitting,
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
                label: AppStrings.locationLabel,
                hint: AppStrings.locationHint,
                controller: _locationController,
                prefixIcon: Icons.place_outlined,
                enabled: !submitting,
                maxLength: 255,
                textInputAction: TextInputAction.done,
                validator: validatorFor(_location, (_) => null),
                onChanged: (_) => clearServerError(_location),
                onFieldSubmitted: (_) => _save(),
              ),
              const SizedBox(height: 24),
              SubmitButton(
                label: AppStrings.saveChanges,
                loading: submitting,
                onPressed: _save,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
