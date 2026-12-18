/// Base class for expected domain errors returned to the presentation layer.
sealed class DomainException {
  const DomainException();

  @override
  int get hashCode => runtimeType.hashCode;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;

    return other is DomainException && runtimeType == other.runtimeType;
  }
}

/// The link does not match a supported input format.
final class InvalidServerLinkException extends DomainException {
  const InvalidServerLinkException();
}

/// The subscription URL rejected the supplied credentials.
final class UnauthorizedSubscriptionUrlException extends DomainException {
  const UnauthorizedSubscriptionUrlException();
}

/// The subscription URL could not be reached or returned an unusable response.
final class UnreachableSubscriptionUrlException extends DomainException {
  const UnreachableSubscriptionUrlException();
}

/// The TrustTunnel link could not be imported.
final class ServerLinkAddFailedException extends DomainException {
  const ServerLinkAddFailedException();
}
