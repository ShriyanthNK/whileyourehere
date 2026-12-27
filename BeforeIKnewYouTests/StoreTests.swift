import Foundation
import StoreKit
import StoreKitTest
import Testing
@testable import BeforeIKnewYou

/// Real StoreKit against the local product file. One at a time, because the test store is shared.
@Suite(.serialized) @MainActor
struct StoreTests {
    private final class Here {}

    private func store() throws -> SKTestSession {
        let url = try #require(Bundle(for: Here.self).url(forResource: "Products", withExtension: "storekit"))
        let session = try SKTestSession(contentsOf: url)
        session.resetToDefaultState()
        session.clearTransactions()
        session.disableDialogs = true
        return session
    }

    private func subscriptions() -> Subscriptions {
        let defaults = UserDefaults(suiteName: "store-tests")!
        defaults.removePersistentDomain(forName: "store-tests")
        return Subscriptions(defaults: defaults, now: { .now })
    }

    private func offer(_ kind: PlanKind, from plan: Subscriptions) async throws -> Offer {
        await plan.load()
        return try #require(plan.offers.first { $0.kind == kind })
    }

    /// The test store takes a moment to catch up after being told to change something.
    private func until(_ plan: Subscriptions, _ done: () -> Bool) async {
        for _ in 0..<40 {
            await plan.refresh()
            if done() { return }
            try? await Task.sleep(for: .milliseconds(250))
        }
    }

    @Test func pricesAndTrialComeFromTheStore() async throws {
        let session = try store()
        defer { session.clearTransactions() }
        let plan = subscriptions()
        let yearly = try await offer(.yearly, from: plan)
        let monthly = try await offer(.monthly, from: plan)
        #expect(yearly.displayPrice == "$39.99")
        #expect(yearly.trialDays == 14)
        #expect(yearly.trialWords == "2 free weeks")
        #expect(yearly.perMonth == "$3.33")
        #expect(monthly.displayPrice == "$7.99")
        #expect(monthly.trialDays == nil)
        #expect(!plan.entitled)
    }

    @Test func theTrialOpensEverythingAndCancellingIsNoticed() async throws {
        let session = try store()
        defer { session.clearTransactions() }
        let plan = subscriptions()
        #expect(await plan.buy(try await offer(.yearly, from: plan)) == .bought)
        #expect(plan.entitled)
        #expect(plan.status?.trial == true)
        #expect(plan.status?.willRenew == true)

        let transaction = try #require(session.allTransactions().first)
        try session.disableAutoRenewForTransaction(identifier: transaction.identifier)
        await until(plan) { plan.status?.willRenew == false }
        // Still theirs until it runs out.
        #expect(plan.entitled)
        #expect(plan.status?.willRenew == false)

        try session.expireSubscription(productIdentifier: Subscriptions.yearlyID)
        await until(plan) { !plan.entitled }
        #expect(!plan.entitled)
    }

    @Test func monthlyHasNoTrial() async throws {
        let session = try store()
        defer { session.clearTransactions() }
        let plan = subscriptions()
        #expect(await plan.buy(try await offer(.monthly, from: plan)) == .bought)
        #expect(plan.status?.kind == .monthly)
        #expect(plan.status?.trial == false)
    }

    @Test func aSecondPhoneGetsThePlanBack() async throws {
        let session = try store()
        defer { session.clearTransactions() }
        let first = subscriptions()
        #expect(await first.buy(try await offer(.yearly, from: first)) == .bought)
        let second = subscriptions()
        await second.refresh()
        #expect(second.entitled)
    }

    @Test func aRefundTakesItBack() async throws {
        let session = try store()
        defer { session.clearTransactions() }
        let plan = subscriptions()
        #expect(await plan.buy(try await offer(.yearly, from: plan)) == .bought)
        let transaction = try #require(session.allTransactions().first)
        try session.refundTransaction(identifier: transaction.identifier)
        await until(plan) { !plan.entitled }
        #expect(!plan.entitled)
    }

    @Test func aDeclinedPaymentKeepsAccessInTheGracePeriod() async throws {
        let session = try store()
        defer { session.clearTransactions() }
        session.billingGracePeriodIsEnabled = true
        session.shouldEnterBillingRetryOnRenewal = true
        let plan = subscriptions()
        #expect(await plan.buy(try await offer(.monthly, from: plan)) == .bought)
        try session.forceRenewalOfSubscription(productIdentifier: Subscriptions.monthlyID)
        await until(plan) { plan.status?.paymentProblem == true }
        #expect(plan.status?.paymentProblem == true)
        #expect(plan.entitled)
    }

    @Test func aDeclinedPurchaseUnlocksNothing() async throws {
        let session = try store()
        defer { session.clearTransactions() }
        let plan = subscriptions()
        let yearly = try await offer(.yearly, from: plan)
        session.failTransactionsEnabled = true
        #expect(await plan.buy(yearly) == .failed)
        #expect(!plan.entitled)
    }
}
