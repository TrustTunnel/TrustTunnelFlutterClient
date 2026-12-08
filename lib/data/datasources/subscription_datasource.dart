/// The boundary for updating a subscription through the VPN SDK.
abstract interface class SubscriptionDataSource {
  /// Returns updated endpoint TOML, or null when the operation fails or is unavailable.
  ///
  /// [endpointToml] contains the endpoint and its subscription section.
  Future<String?> refresh(String endpointToml);
}

/// Reports the operation as unavailable until the plugin exposes it.
final class UnavailableSubscriptionDataSource implements SubscriptionDataSource {
  /// Creates the temporary SDK adapter.
  const UnavailableSubscriptionDataSource();

  @override
  Future<String?> refresh(String endpointToml) async => null;
}
