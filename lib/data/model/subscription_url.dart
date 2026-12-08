/// An HTTPS subscription URL that can contain Basic Auth credentials.
final class SubscriptionUrl {
  /// The URL sent to the subscription adapter.
  final Uri requestUri;

  const SubscriptionUrl._(this.requestUri);

  /// Parses an HTTPS URL with a host. Returns null for other values.
  static SubscriptionUrl? tryParse(String? value) {
    final uri = value == null ? null : Uri.tryParse(value);
    if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) {
      return null;
    }

    return SubscriptionUrl._(uri);
  }

  /// The URL shown to the user, with the credentials removed.
  Uri get displayUri => requestUri.replace(userInfo: '');

  @override
  int get hashCode => requestUri.hashCode;

  @override
  String toString() => 'SubscriptionUrl(<redacted>)';

  @override
  bool operator ==(Object other) => other is SubscriptionUrl && other.requestUri == requestUri;

  /// Adds Basic Auth credentials supplied in the form.
  ///
  /// Two empty fields leave the link available without authentication.
  SubscriptionUrl withCredentials(String username, String password) {
    if (username.isEmpty && password.isEmpty) {
      return this;
    }

    return SubscriptionUrl._(
      requestUri.replace(
        userInfo: '${Uri.encodeComponent(username)}:${Uri.encodeComponent(password)}',
      ),
    );
  }
}
