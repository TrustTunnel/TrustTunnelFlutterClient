import 'package:flutter/services.dart';
import 'package:trusttunnel/common/controller/concurrency/sequential_controller_handler.dart';
import 'package:trusttunnel/common/controller/controller/state_controller.dart';
import 'package:trusttunnel/data/model/subscription_url.dart';
import 'package:trusttunnel/feature/server/subscription/controller/subscription_details_state.dart';
import 'package:trusttunnel/feature/server/subscription/model/subscription_refresh_result.dart';

/// Manages refresh feedback and copying the URL in the server details form.
final class SubscriptionDetailsController extends BaseStateController<SubscriptionDetailsState>
    with SequentialControllerHandler {
  final void Function(String, ValueChanged<SubscriptionRefreshResult>) _requestRefresh;

  SubscriptionDetailsController({
    required this._requestRefresh,
  }) : super(initialState: const SubscriptionDetailsState.idle());

  /// Refreshes [serverId] and calls [onUpdated] if its endpoint changes.
  void refresh(String serverId, {required VoidCallback onUpdated}) => handle(
    () {
      if (state.loading) {
        return;
      }

      setState(const SubscriptionDetailsState.loading());
      _requestRefresh(serverId, (result) => _onRefreshed(result, onUpdated));
    },
    errorHandler: (_, _) => setState(const SubscriptionDetailsState.error()),
  );

  /// Clears the previous failure after a successful refresh of the saved server.
  void refreshTimeChanged() => handle(() {
    if (state.refreshFailed) {
      setState(const SubscriptionDetailsState.idle());
    }
  });

  /// Copies the display URL with credentials removed.
  void copyUrl(
    SubscriptionUrl url, {
    required VoidCallback onCopied,
    required VoidCallback onError,
  }) => handle(
    () async {
      await Clipboard.setData(ClipboardData(text: url.displayUri.toString()));
      onCopied();
    },
    errorHandler: (_, _) => onError(),
  );

  void _onRefreshed(SubscriptionRefreshResult result, VoidCallback onUpdated) => handle(() {
    if (result == SubscriptionRefreshResult.failed) {
      setState(const SubscriptionDetailsState.error());

      return;
    }

    setState(const SubscriptionDetailsState.idle());
    if (result == SubscriptionRefreshResult.updated) {
      onUpdated();
    }
  });
}
