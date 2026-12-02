import 'package:eaduan/core/config/api_paths.dart';
import 'package:eaduan/core/config/app_config.dart';
import 'package:eaduan/core/theme/app_colors.dart';
import 'package:eaduan/core/theme/app_theme.dart';
import 'package:eaduan/core/theme/status_colors.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('base URL lalai dan laluan API digabung dengan betul', () {
    expect(AppConfig.baseUrl, 'https://aduan.akaun2u.my');
    expect(
      AppConfig.apiUri(ApiPaths.login).toString(),
      'https://aduan.akaun2u.my/api/v1/login',
    );
    expect(
      AppConfig.apiUri(
        ApiPaths.complaints,
        query: {'status': 'new'},
      ).toString(),
      'https://aduan.akaun2u.my/api/v1/complaints?status=new',
    );
    expect(ApiPaths.complaintImage('a', 'b'), '/api/v1/complaints/a/images/b');
  });

  test('tema Material 3 memakai warna jenama', () {
    final theme = AppTheme.light;
    expect(theme.useMaterial3, isTrue);
    expect(theme.colorScheme.primary, AppColors.navy);
    expect(theme.colorScheme.secondary, AppColors.teal);
    expect(theme.colorScheme.surface, AppColors.white);
    expect(theme.extension<StatusColors>(), isNotNull);
  });
}
