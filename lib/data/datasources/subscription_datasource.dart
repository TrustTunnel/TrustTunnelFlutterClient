/// The boundary for updating a subscription through the VPN SDK.
abstract interface class SubscriptionDataSource {
  /// Returns the endpoint TOML after a successful fetch.
  ///
  /// [endpointToml] contains the endpoint and its subscription section.
  Future<String> refresh(String endpointToml);
}
