import XCTest
import StoreKit
import StoreKitTest
@testable import liftoff_clone

final class ProTests: XCTestCase {
    @MainActor
    func testLocalSubscription() async throws {
        let session = try SKTestSession(configurationFileNamed: "Liftoff")
        session.resetToDefaultState()
        session.clearTransactions()
        session.disableDialogs = true
        defer { session.clearTransactions() }
        let store = ProStore()
        await store.refresh()
        XCTAssertFalse(store.unlocked)
        let products = try await Product.products(for: [ProStore.productID])
        let product = try XCTUnwrap(products.first)
        XCTAssertEqual(product.type, .autoRenewable)
        let purchase = try await session.buyProduct(identifier: product.id)
        await store.refresh()
        XCTAssertTrue(store.unlocked)
        try session.refundTransaction(identifier: UInt(purchase.id))
        // Refund notifications arrive asynchronously from the local StoreKit service.
        for _ in 0..<50 {
            await store.refresh()
            if !store.unlocked { break }
            try await Task.sleep(for: .milliseconds(100))
        }
        XCTAssertFalse(store.unlocked)
    }
}
