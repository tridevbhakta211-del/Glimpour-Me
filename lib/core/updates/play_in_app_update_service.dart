import 'package:flutter/foundation.dart';
import 'package:in_app_update/in_app_update.dart';

class PlayInAppUpdateService {
  PlayInAppUpdateService._();
  static final PlayInAppUpdateService instance = PlayInAppUpdateService._();

  bool _checkedThisSession = false;

  Future<bool> checkAndStartFlexibleUpdate({
    VoidCallback? onDownloadedReadyToInstall,
  }) async {
    if (_checkedThisSession) return false;
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return false;
    _checkedThisSession = true;

    try {
      final info = await InAppUpdate.checkForUpdate();
      if (info.updateAvailability != UpdateAvailability.updateAvailable ||
          !info.flexibleUpdateAllowed) {
        return false;
      }

      final result = await InAppUpdate.startFlexibleUpdate();
      if (result == AppUpdateResult.success) {
        onDownloadedReadyToInstall?.call();
        return true;
      }
    } catch (_) {
      // Sideloaded builds, emulators, or Play-unavailable states safely no-op.
    }
    return false;
  }

  Future<void> completeFlexibleUpdate() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      await InAppUpdate.completeFlexibleUpdate();
    } catch (_) {}
  }
}
