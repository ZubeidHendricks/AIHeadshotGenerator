# AIHeadshotGenerator

Generated from niche `ai-headshot` (AI Image, tier S, score 88).

**Utility:** Turn selfies into professional headshots
**Primary ASO keyword:** `ai headshot`
**Also target:** `professional headshot`, `linkedin photo`, `ai photo`, `headshot generator`
**Paywall hook:** Generate HD headshots, more styles/outfits, no watermark

> Proven buyer intent; FAL/Replicate model behind it. Differentiate by niche: realtors, nurses, devs.

## Build it

```bash
brew install xcodegen        # once
cd AIHeadshotGenerator
xcodegen generate
open AIHeadshotGenerator.xcodeproj
```

The app runs immediately on a MockPurchaseProvider (real paywall UI, fake
purchases). To go live:

1. Replace `revenueCatKey` in `Sources/App.swift` with your RevenueCat key.
2. In App Store Connect create products `ai-headshot_yearly` and `ai-headshot_weekly`,
   map them into a RevenueCat offering, entitlement id `premium`.
3. Build the real feature in `Sources/ContentView.swift`.
4. **Guideline 4.3:** make the function, UI, screenshots and keywords genuinely
   distinct from any sibling app. Re-niche, never reskin.

Bundle id: `com.zubeid.aiheadshot`

## Ship to TestFlight

This app ships with a Fastlane lane + GitHub Actions workflow. One-time account
setup (API key, signing) is documented in the kit's `Tools/appgen/DEPLOYMENT.md`.
Once your GitHub secrets are set, trigger the **TestFlight** workflow (or push a
`v*` tag), or run locally:

```bash
bundle install
bundle exec fastlane beta
```

## Engagement (see ../PLAYBOOK.md)

Variable reward (pattern 5, max-2-mechanics rule): each generated headshot is
revealed with a spring scale+opacity animation and a "Best shot" flourish, with
a success haptic when the first result per selfie lands. Anticipation, not loss
aversion — no streaks, points, or badges.
