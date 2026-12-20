# Fitness App

Personal, local-first fitness and nutrition tracker for iPhone. SwiftUI + SwiftData, iOS 17+, no third-party packages, no accounts, no paid services.

## Layout
- `Packages/FitnessCore`: pure-Swift domain logic (progression engine, warm-ups, nutrition maths, unit conversion, timer, previous-performance lookup) with unit tests.
- `FitnessApp`: the app (design system, SwiftData models, seed data, features).
- `FitnessAppTests`: persistence tests.
- `project.yml`: XcodeGen spec. The `.xcodeproj` is generated, not committed (`brew install xcodegen && xcodegen generate`).

## Build without a Mac
GitHub Actions (`.github/workflows/ci.yml`) runs the tests and produces an unsigned `FitnessApp.ipa` artifact on every push. Download it from the run's Artifacts section and sideload it with AltStore or Sideloadly using a free Apple ID (re-sign every 7 days).
