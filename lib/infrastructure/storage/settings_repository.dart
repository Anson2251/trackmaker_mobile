import '../../core/error/app_error.dart';
import '../../core/result/result.dart';
import '../../domain/settings/app_settings.dart';

abstract interface class SettingsRepository {
  Future<Result<AppSettings, AppError>> loadSettings();

  Future<Result<void, AppError>> saveSettings(AppSettings settings);
}
