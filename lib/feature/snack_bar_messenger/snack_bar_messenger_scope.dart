import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:trusttunnel/feature/snack_bar_messenger/model/messenger_action.dart';

/// Host for routing snack bar actions to registered messengers via InheritedModel.
///
/// Place this widget at the root of your app (e.g., in `MaterialApp.builder`).
///
/// Usage:
/// ```dart
/// SnackBarMessengerScope(
///   child: MaterialApp(...),
/// )
/// ```
///
/// To show a message:
/// ```dart
/// SnackBarMessengerScope.of(context).showSnackBar(
///   aspect: MyModule.messengerId,
///   snackBar: snackBar,
///   snackBarId: snackBarId,
/// );
/// ```
///
/// [CustomScaffoldMessenger] subscribes to its aspect via [SnackBarMessengerScope.actionOf]
/// and reacts to action changes in [didChangeDependencies].
class SnackBarMessengerScope extends StatefulWidget {
  final Widget child;

  const SnackBarMessengerScope({
    super.key,
    required this.child,
  });

  /// Gets the host state. Throws if not found.
  static SnackBarMessengerScopeState of(BuildContext context) {
    final state = context.findAncestorStateOfType<SnackBarMessengerScopeState>();
    if (state == null) {
      throw FlutterError(
        'SnackBarMessengerScope.of() called with a context that does not contain a SnackBarMessengerScope.\n'
        'Ensure that SnackBarMessengerScope is an ancestor of the context used.',
      );
    }

    return state;
  }

  /// Gets the current action for a specific [aspect].
  ///
  /// This method subscribes the caller to changes for this aspect only.
  static MessengerAction? actionOf(BuildContext context, MessengerAspect aspect) =>
      InheritedModel.inheritFrom<SnackBarMessengerScopeModel>(
        context,
        aspect: aspect,
      )?.actions[aspect];

  @override
  State<SnackBarMessengerScope> createState() => SnackBarMessengerScopeState();
}

class SnackBarMessengerScopeState extends State<SnackBarMessengerScope> {
  Map<MessengerAspect, MessengerAction> _actions = {};

  @override
  Widget build(BuildContext context) => SnackBarMessengerScopeModel(
    actions: _actions,
    child: widget.child,
  );

  /// Shows a snack bar via action for the given [aspect].
  void showSnackBar({
    required MessengerAspect aspect,
    required SnackBar snackBar,
    required SnackBarId snackBarId,
  }) => _sendAction(
    aspect,
    ShowSnackBarAction(snackBar: snackBar, snackBarId: snackBarId),
  );

  /// Hides a snack bar with animation via action for the given [aspect].
  void hideSnackBar({
    required MessengerAspect aspect,
    required SnackBarId snackBarId,
  }) => _sendAction(
    aspect,
    HideSnackBarAction(snackBarId: snackBarId),
  );

  void _sendAction(MessengerAspect aspect, MessengerAction action) {
    if (!mounted) {
      return;
    }

    setState(() {
      _actions = <MessengerAspect, MessengerAction>{
        ..._actions,
        aspect: action,
      };
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _actions[aspect] != action) {
        return;
      }

      setState(() {
        _actions = Map<MessengerAspect, MessengerAction>.of(_actions)..remove(aspect);
      });
    });
  }
}

class SnackBarMessengerScopeModel extends InheritedModel<MessengerAspect> {
  final Map<MessengerAspect, MessengerAction> actions;

  const SnackBarMessengerScopeModel({
    super.key,
    required this.actions,
    required super.child,
  });

  @override
  bool updateShouldNotify(SnackBarMessengerScopeModel oldWidget) => !mapEquals(actions, oldWidget.actions);

  @override
  bool updateShouldNotifyDependent(
    SnackBarMessengerScopeModel oldWidget,
    Set<MessengerAspect> dependencies,
  ) {
    for (final aspect in dependencies) {
      if (actions[aspect] != oldWidget.actions[aspect]) {
        return true;
      }
    }

    return false;
  }
}
