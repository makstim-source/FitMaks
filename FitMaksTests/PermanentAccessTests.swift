//
//  PermanentAccessTests.swift
//  FitMaksTests
//
//  Pro without a subscription, tied to the iCloud account (1.6.26).
//

import Foundation
import Testing
@testable import FitMaks

struct PermanentAccessTests {
    private let mine = PermanentAccess.accountHash(recordName: "_owner")
    private let other = PermanentAccess.accountHash(recordName: "_someone")

    @Test func hashIsStableAndHidesTheAccount() {
        #expect(mine == PermanentAccess.accountHash(recordName: "_owner"))
        #expect(mine != other)
        #expect(mine.count == 64)
        #expect(!mine.contains("owner"))
    }

    @Test func onlyListedAccountsGetAccess() {
        let closed = PermanentAccess.AccessList(accounts: [mine], enrollment: false)
        #expect(PermanentAccess.decision(account: mine, list: closed, isTestFlight: false) == .granted)
        #expect(PermanentAccess.decision(account: mine, list: closed, isTestFlight: true) == .granted)
        #expect(PermanentAccess.decision(account: other, list: closed, isTestFlight: false) == .none)
        #expect(PermanentAccess.decision(account: other, list: closed, isTestFlight: true) == .none)
    }

    @Test func onlyTestFlightClaimsAPlaceWhileEnrollmentIsOpen() {
        let open = PermanentAccess.AccessList(accounts: [], enrollment: true)
        #expect(PermanentAccess.decision(account: mine, list: open, isTestFlight: true) == .claim)
        #expect(PermanentAccess.decision(account: mine, list: open, isTestFlight: false) == .none)
    }
}
