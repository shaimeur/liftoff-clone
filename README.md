# Liftoff

An iPhone strength log built with SwiftUI, Charts and StoreKit 2. The first version is for lifters who want to repeat a routine, see their last weights and build a weekly habit. It works without a Liftoff account.

<img src="docs/dashboard.png" alt="Liftoff home screen showing rank, weekly training days and workout routines" width="310" />

## Try it in Xcode

1. Open `liftoff-clone.xcodeproj` in Xcode 27.3. The repository uses Xcode’s newer `project.xcproj` format. The deployment target is iOS 17.
2. Select the **MyApp** scheme and an installed iPhone simulator. Press **⌘R**. There are no package dependencies or API keys.
3. Pick **Push Day**. Enter a weight in kg and reps, then tap the circle to log a set. Use **0** for bodyweight. Tap the checkmark again to edit a completed set.
4. Minimize and resume with the center button. Choose **Finish → Finish workout**. Open the session in **Profile → Workout history** to inspect, repeat or delete it.
5. Tap the weekly goal or **Profile → Training setup** to change the weekly target, rest timer, name, goal and experience level.
6. Run the tests with **⌘U**. The suite includes a StoreKit purchase and refund, local data migration, XP and volume calculations, and simulator workout flows.

The command-line equivalent on a Mac with an iPhone 17 simulator is

```sh
xcodebuild -project liftoff-clone.xcodeproj -scheme MyApp \
  -destination 'platform=iOS Simulator,name=iPhone 17,OS=latest' \
  -parallel-testing-enabled NO test
```

## Product boundaries

- **Free** includes Push, Pull, Leg, Full Body and custom sessions, 24 exercises, a rest countdown, history, daily volume and ranks. A new profile starts with 500 XP. Each checked set adds 20 XP on completion. Deleting a session reverses its XP. Weekly goals count distinct training days using the device calendar.
- **Squad** tracks your own weekly set challenge. Share the invitation or a result using the iOS share sheet. Friends compare results themselves. There are no online accounts, live leaderboards or synchronized scores.
- **Pro** shows sets by muscle group and the best estimated one-rep max for each exercise by session. Only loaded sets of 1–10 reps qualify. The app uses the recorded load for singles and the Epley formula for 2–10 reps. These estimates are for reviewing trends.
- **Storage** uses an atomic JSON file in Application Support and UserDefaults for preferences. The first successful save migrates the original `liftoff.workouts.v1` data. An unreadable file blocks writes to protect existing workouts. There is no app-managed backup or cross-device sync. Deleting the app can erase the workout history.

## Test Pro locally

Run through Xcode, open the gold **Pro** button and use Apple's test purchase dialog. The scheme points to `Liftoff.storekit` under **Edit Scheme → Run → Options → StoreKit Configuration**. The local US price of **$4.99/month** is a pricing hypothesis. Local StoreKit testing does not bill anyone. Use **Debug → StoreKit → Manage Transactions** to simulate renewals and refunds. Verify that the charts appear after purchase and access ends after revocation. The app reads verified StoreKit entitlements on launch, foregrounding and transaction updates.

## First pilot and release

1. Recruit a small group from one gym. During the first week, observe whether each person can log a set without coaching, return for another training day and find the repeat button. Ask what they currently use and which progress screen they would pay to keep. The app sends no analytics. Collect feedback directly with consent.
2. Before distributing, check naming rights for Liftoff, select your Apple Developer team and replace the development bundle identifier with a registered one. Changing the identifier creates a separate app container. Use a stable identifier before the pilot.
3. In App Store Connect, set up the app, paid agreements, tax and banking, and an auto-renewable subscription group with product ID `liftoff.pro.monthly`. Choose actual storefront pricing and localize product names and descriptions. Configure the privacy policy and terms, add working links to the subscription screen, and review the privacy manifest and App Privacy responses.
4. Switch the Run scheme’s StoreKit configuration to **None** for App Store sandbox testing. Verify purchase, restore, cancellation, expiry, refunds and offline behavior on a physical iPhone. Check accessibility, small screens, storage failure and the oldest supported iOS version.
5. Archive a signed Release build, upload it to TestFlight and collect pilot feedback before submitting the app and subscription for review. The repository includes no production signing credentials or published products.
