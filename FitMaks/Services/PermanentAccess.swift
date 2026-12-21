import CloudKit
import CryptoKit
import Foundation
import StoreKit

/// Pro without a subscription for accounts on the server's access list (the owner). It is tied to the iCloud account,
/// so it survives a reinstall or a new phone and works in TestFlight and App Store builds alike.
///
/// Nobody's id leaves the phone: the app downloads the short list of salted hashes and compares its own hash here.
/// The one exception is a TestFlight build while enrollment is open (server vars ACCESS_ENROLL_UNTIL, ACCESS_PLACES):
/// it sends its hash once to claim the place. App Review also runs in the sandbox, so never submit a version while
/// enrollment is open.
enum PermanentAccess {
    struct AccessList: Codable, Equatable {
        var accounts: [String]
        var enrollment: Bool
    }

    enum Decision: Equatable {
        case granted
        case claim
        case none
    }

    /// The hash of the iCloud account that has the access; kept so it also works offline.
    static let storageKey = "permanentAccessAccount"

    static var isRemembered: Bool {
        !(UserDefaults.standard.string(forKey: storageKey) ?? "").isEmpty
    }

    static func accountHash(recordName: String) -> String {
        SHA256.hash(data: Data("shapeforge-access-v1:\(recordName)".utf8))
            .map { String(format: "%02x", $0) }
            .joined()
    }

    static func decision(account: String, list: AccessList, isTestFlight: Bool) -> Decision {
        if list.accounts.contains(account) { return .granted }
        return isTestFlight && list.enrollment ? .claim : .none
    }

    /// Returns whether this phone has permanent access. Any failure (offline, no iCloud) keeps what was known before.
    static func refresh() async -> Bool {
        guard let account = await currentAccountHash() else { return isRemembered }
        if UserDefaults.standard.string(forKey: storageKey) == account { return true }

        let isTestFlight = await isTestFlightBuild()
        guard let list = await send(method: "GET", account: nil, fresh: isTestFlight) else { return isRemembered }

        var granted = false
        switch decision(account: account, list: list, isTestFlight: isTestFlight) {
        case .granted:
            granted = true
        case .claim:
            granted = await send(method: "POST", account: account, fresh: true)?.accounts.contains(account) ?? false
        case .none:
            break
        }

        if granted {
            UserDefaults.standard.set(account, forKey: storageKey)
        } else {
            // another iCloud account is signed in on this phone now
            UserDefaults.standard.removeObject(forKey: storageKey)
        }
        return granted
    }

    private static func currentAccountHash() async -> String? {
        #if targetEnvironment(simulator)
        return nil
        #else
        guard let id = try? await CKContainer(identifier: "iCloud.MaksTim.FitMaks").userRecordID() else { return nil }
        return accountHash(recordName: id.recordName)
        #endif
    }

    private static func isTestFlightBuild() async -> Bool {
        guard case .verified(let transaction)? = try? await AppTransaction.shared else { return false }
        return transaction.environment == .sandbox
    }

    private static func send(method: String, account: String?, fresh: Bool) async -> AccessList? {
        guard let url = URL(string: "\(GeminiService.aiProxyBaseURL)/v1/access") else { return nil }
        var request = URLRequest(url: url, timeoutInterval: 20)
        request.httpMethod = method
        if fresh { request.cachePolicy = .reloadIgnoringLocalCacheData }
        request.setValue(Config.aiAppToken, forHTTPHeaderField: "X-App-Token")
        if let account {
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.httpBody = try? JSONEncoder().encode(["account": account])
        }
        guard
            let (data, response) = try? await URLSession.shared.data(for: request),
            (response as? HTTPURLResponse)?.statusCode == 200
        else { return nil }
        return try? JSONDecoder().decode(AccessList.self, from: data)
    }
}
