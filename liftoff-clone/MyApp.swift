import SwiftUI

@main struct MyApp: App {
    var body: some Scene {
        WindowGroup {
            #if DEBUG
            // Let hosted tests configure their own StoreKit session before any entitlement queries.
            if NSClassFromString("XCTestCase") == nil {
                ContentView()
            }
            #else
            ContentView()
            #endif
        }
    }
}
