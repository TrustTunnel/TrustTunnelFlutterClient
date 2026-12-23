import 'package:flutter/material.dart';

typedef SnackBarId = String;

/// Typed aspect for [CustomScaffoldMessenger] instances.
///
/// Each screen can define its own [MessengerAspect] to target a specific
/// scaffold messenger for showing snack bars.
///
/// Example:
/// ```dart
/// // In a screen's API or DI
/// static const recipientDetailsMessenger = 'detailed_recipient.details';
/// ```
typedef MessengerAspect = String;

/// Sealed class representing messenger actions.
///
/// Used to communicate between [SnackBarMessengerScope] and [CustomScaffoldMessenger]
/// via the InheritedModel pattern.
sealed class MessengerAction {
  const MessengerAction();
}

/// Action to show a snack bar.
final class ShowSnackBarAction extends MessengerAction {
  final SnackBar snackBar;
  final SnackBarId snackBarId;

  const ShowSnackBarAction({
    required this.snackBar,
    required this.snackBarId,
  });

  @override
  int get hashCode => Object.hash(snackBarId, snackBar);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ShowSnackBarAction && runtimeType == other.runtimeType && snackBarId == other.snackBarId;
}

/// Action to hide a snack bar with animation.
final class HideSnackBarAction extends MessengerAction {
  final SnackBarId snackBarId;

  const HideSnackBarAction({required this.snackBarId});

  @override
  int get hashCode => snackBarId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is HideSnackBarAction && runtimeType == other.runtimeType && snackBarId == other.snackBarId;
}
