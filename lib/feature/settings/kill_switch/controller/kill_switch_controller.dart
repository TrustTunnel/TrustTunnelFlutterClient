import 'package:flutter/foundation.dart';
import 'package:trusttunnel/common/controller/concurrency/sequential_controller_handler.dart';
import 'package:trusttunnel/common/controller/controller/state_controller.dart';
import 'package:trusttunnel/common/error/exception_utils.dart';
import 'package:trusttunnel/data/repository/kill_switch_settings_repository.dart';
import 'package:trusttunnel/feature/settings/kill_switch/controller/kill_switch_state.dart';

/// Publishes the confirmed Kill Switch setting and serializes writes to storage.
final class KillSwitchController extends BaseStateController<KillSwitchState> with SequentialControllerHandler {
  final KillSwitchSettingsRepository _repository;

  KillSwitchController({
    required this._repository,
    super.initialState = const KillSwitchState.loading(enabled: null),
  });

  /// Loads the saved setting before consumers build their VPN configuration.
  void fetch() => handle(
    () async {
      setState(KillSwitchState.loading(enabled: state.enabled));
      final enabled = await _repository.isEnabled();
      setState(KillSwitchState.idle(enabled: enabled));
    },
    errorHandler: _onError,
  );

  /// Saves [enabled] if it differs from the confirmed value and calls [onError] if saving fails.
  void setEnabled(
    bool enabled, {
    VoidCallback? onError,
  }) => handle(
    () async {
      if (enabled == state.enabled) {
        return;
      }

      setState(KillSwitchState.loading(enabled: state.enabled));
      await _repository.setEnabled(enabled);
      setState(KillSwitchState.idle(enabled: enabled));
    },
    errorHandler: (error, stackTrace) {
      _onError(error, stackTrace);
      onError?.call();
    },
    completionHandler: () {
      final confirmed = state.enabled;
      if (state.error != null && confirmed != null) {
        setState(KillSwitchState.idle(enabled: confirmed));
      }
    },
  );

  void _onError(Object error, StackTrace _) => setState(
    KillSwitchState.error(
      enabled: state.enabled,
      error: ExceptionUtils.toPresentationException(exception: error),
    ),
  );
}
