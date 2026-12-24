/// Storage for the global Kill Switch preference.
abstract interface class KillSwitchSettingsDataSource {
  /// Returns the saved setting, or true if no value has been stored.
  Future<bool> isEnabled();

  Future<void> setEnabled(bool enabled);
}
