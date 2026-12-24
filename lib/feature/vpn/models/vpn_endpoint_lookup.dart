/// Tracks the endpoint lookup for a single connection request.
enum VpnEndpointLookup {
  /// A user command still needs to start the lookup.
  required,

  /// The lookup or its five-second deadline is pending.
  waiting,

  /// The connection can proceed with the available configuration.
  completed,
}
