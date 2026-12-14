/// Storage for the global Kill Switch preference.
abstract interface class KillSwitchSettingsDataSource {
  /// Whether Kill Switch is enabled. Defaults to true before the first write.
  bool get enabled;

  /// Stores [enabled] and returns whether the write succeeded.
  Future<bool> setEnabled(bool enabled);
}
