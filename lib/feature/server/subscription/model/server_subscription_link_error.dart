/// The feedback shown by the link form after a failed submission.
enum ServerSubscriptionLinkError {
  /// The input has an unsupported link format.
  invalidLink,

  /// The controller could not import the link or save the server.
  importFailed,
}
