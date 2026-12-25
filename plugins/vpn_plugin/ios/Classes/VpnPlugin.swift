import Flutter
import Foundation
import NetworkExtension
import TrustTunnelClient
import VpnClientFramework

public class VpnPlugin: NSObject, FlutterPlugin {
    private static var vpnApi: IVpnManagerImpl?
    private static var deepLink: IDeepLink?

    /// Enables subscription fetches without creating a VPN manager in the engine.
    public static func registerSubscription(with messenger: FlutterBinaryMessenger) {
        ISubscriptionSetup.setUp(binaryMessenger: messenger, api: ISubscriptionImpl())
    }

    public static func register(with registrar: FlutterPluginRegistrar) {
        let messenger = registrar.messenger()

        // TODO: Made separated plugin initialization
        // Konstantin Gorynin <k.gorynin@adguard.com>, 25 August 2025
        // Setup all platform managers
        let vpnImpl = IVpnManagerImpl(bundleIdentifier: "com.adguard.TrustTunnel.Extension",
                                              appGroup: "group.com.adguard.TrustTunnel")
        IVpnManagerSetup.setUp(binaryMessenger: messenger, api: vpnImpl)

        let deepLinkImpl = IDeepLinkImpl()
        IDeepLinkSetup.setUp(binaryMessenger: messenger, api: deepLinkImpl)

        registerSubscription(with: messenger)

        let events = FlutterEventChannel(
            name: "vpn_plugin_event_channel", binaryMessenger: messenger)
        events.setStreamHandler(vpnImpl)

        let events_querylog = FlutterEventChannel(
            name: "vpn_plugin_event_channel_query_log", binaryMessenger: messenger)
        events_querylog.setStreamHandler(vpnImpl.queryLogHandler)

        self.vpnApi = vpnImpl
    }
}

final class IVpnManagerImpl: NSObject, IVpnManager, FlutterStreamHandler {
    private var eventSink: FlutterEventSink?
    private let bundleIdentifier: String
    private var vpnManager: VpnManager?
    var queryLogHandler = QueryLogStreamHandler()
    
    init(bundleIdentifier: String, appGroup: String) {
        self.bundleIdentifier = bundleIdentifier
        super.init()
        self.vpnManager = VpnManager(bundleIdentifier: bundleIdentifier, appGroup: appGroup, stateChangeCallback: { [weak self] newState in
            self?.state = VpnManagerState(rawValue: newState)!
        },
        connectionInfoCallback: { [weak self] info in
            DispatchQueue.main.async {
                self?.queryLogHandler.emitQueryLog(info)
            }
        })
    }

    private var state: VpnManagerState = .disconnected {
        didSet {
            DispatchQueue.main.async {
                self.emitState(self.state)
            }
        }
    }

    // MARK: - IVpnManager (Pigeon HostApi)

    func start(config: String, fallIntoRecovery: Bool) throws {
        vpnManager?.start(config: config, fallIntoRecovery: fallIntoRecovery)
    }

    func hasVpnProfile(completion: @escaping (Result<Bool, Error>) -> Void) {
        NETunnelProviderManager.loadAllFromPreferences { [bundleIdentifier] managers, error in
            if let error {
                completion(.failure(PigeonError(
                    code: "vpn_profile_load_error",
                    message: error.localizedDescription,
                    details: nil)))
                return
            }

            let hasProfile = managers?.contains { manager in
                let configuration = manager.protocolConfiguration as? NETunnelProviderProtocol
                return configuration?.providerBundleIdentifier == bundleIdentifier
            }
            completion(.success(hasProfile ?? false))
        }
    }

    func updateConfiguration(config: String?) throws {
        vpnManager?.updateConfiguration(config: config)
    }

    func stop() throws {
        vpnManager?.stop()
    }

    func getCurrentState() throws -> VpnManagerState {
        return state
    }

    func exportLogs() throws -> [String] {
        return vpnManager?.exportLogs() ?? []
    }

    func clearLogs() throws {
        _ = vpnManager?.clearLogs()
    }

    // MARK: - FlutterStreamHandler (EventChannel)

    func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink)
        -> FlutterError?
    {
        self.eventSink = events
        emitState(state)
        return nil
    }

    func onCancel(withArguments arguments: Any?) -> FlutterError? {
        self.eventSink = nil
        return nil
    }

    private func emitState(_ s: VpnManagerState) {
        eventSink?(s.rawValue)
    }
}

final class QueryLogStreamHandler : NSObject, FlutterStreamHandler {
    private var eventSink: FlutterEventSink?
    private var queue: [String] = []

    override init() {
        super.init()
    }

    func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink)
        -> FlutterError?
    {
        self.eventSink = events
        for log in queue {
            self.eventSink!(log)
        }
        queue = []
        return nil
    }

    func onCancel(withArguments arguments: Any?) -> FlutterError? {
        self.eventSink = nil
        return nil
    }

    func emitQueryLog(_ s: String) {
        if self.eventSink == nil {
            queue.append(s)
        } else {
            self.eventSink!(s)
        }
    }
}

final class IDeepLinkImpl : NSObject, IDeepLink {
    func decode(uri: String) throws -> String {
        return try TrustTunnelDeepLink.decodeDeeplink(_: uri)
    }

    func encode(endpointToml: String) throws -> String {
        return try TrustTunnelDeepLink.encodeDeeplink(_: endpointToml)
    }
}

final class ISubscriptionImpl : NSObject, ISubscription {
    private static let maxConcurrentFetches = 4
    private static let internalErrorCode = "internal_error"

    private let queue: OperationQueue = {
        let queue = OperationQueue()
        queue.name = "com.adguard.trusttunnel.vpn_plugin.subscription"
        queue.qualityOfService = .utility
        queue.maxConcurrentOperationCount = ISubscriptionImpl.maxConcurrentFetches
        return queue
    }()

    func fetchAndApply(
        endpointToml: String,
        completion: @escaping (Result<String, Error>) -> Void
    ) {
        queue.addOperation {
            let result: Result<String, Error>
            do {
                result = .success(try TrustTunnelSubscription.fetchAndApply(endpointToml))
            } catch let error as NSError {
                // Forward the adapter's stable error code and diagnostic message to Flutter.
                // The code is carried in the error user info under the subscription error code key.
                let code = error.userInfo[TrustTunnelSubscriptionErrorCodeKey] as? String
                    ?? ISubscriptionImpl.internalErrorCode
                result = .failure(PigeonError(
                    code: code,
                    message: error.localizedDescription,
                    details: nil))
            } catch {
                result = .failure(PigeonError(
                    code: ISubscriptionImpl.internalErrorCode,
                    message: error.localizedDescription,
                    details: nil))
            }
            DispatchQueue.main.async {
                completion(result)
            }
        }
    }
}
