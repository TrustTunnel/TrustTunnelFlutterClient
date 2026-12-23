import 'package:flutter/material.dart';
import 'package:trusttunnel/feature/snack_bar_messenger/model/messenger_action.dart';
import 'package:trusttunnel/feature/snack_bar_messenger/snack_bar_messenger_scope.dart';

/// A [ScaffoldMessenger] that listens to the parent [SnackBarMessengerScope]
/// and forwards snack bar actions targeted at its [messengerAspects].
class CustomScaffoldMessenger extends ScaffoldMessenger {
  /// Aspects for registering with [SnackBarMessengerScope].
  ///
  /// This messenger will register itself with the nearest
  /// [SnackBarMessengerScope] and can be targeted by these aspects for showing snack bars.
  final Set<MessengerAspect> messengerAspects;

  CustomScaffoldMessenger({
    super.key,
    required super.child,
    required MessengerAspect messengerAspect,
  }) : messengerAspects = {messengerAspect};

  const CustomScaffoldMessenger.multi({
    super.key,
    required super.child,
    required this.messengerAspects,
  });

  @override
  ScaffoldMessengerState createState() => CustomScaffoldMessengerState();
}

class CustomScaffoldMessengerState extends ScaffoldMessengerState {
  SnackBarId? _currentSnackBarId;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    for (final messengerAspect in (widget as CustomScaffoldMessenger).messengerAspects) {
      final action = SnackBarMessengerScope.actionOf(context, messengerAspect);

      switch (action) {
        case null:
          continue;
        case ShowSnackBarAction(:final snackBar, :final snackBarId):
          _showSnackBar(snackBar, snackBarId: snackBarId);
        case HideSnackBarAction(:final snackBarId):
          _hideSnackBarById(snackBarId);
      }
    }
  }

  void _showSnackBar(
    SnackBar snackBar, {
    required SnackBarId snackBarId,
  }) {
    removeCurrentSnackBar();
    _currentSnackBarId = snackBarId;
    showSnackBar(snackBar).closed.then((_) {
      if (_currentSnackBarId == snackBarId) {
        _currentSnackBarId = null;
      }
    });
  }

  void _hideSnackBarById(SnackBarId snackBarId) {
    if (_currentSnackBarId != snackBarId) {
      return;
    }

    _currentSnackBarId = null;
    hideCurrentSnackBar();
  }
}
