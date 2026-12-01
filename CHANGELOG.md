# Changelog

All notable changes to **Xurmo** will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html) (`MAJOR.MINOR.PATCH+BUILD`).

> **How to contribute to this file:**
> When opening a Pull Request, add a concise, user-facing bullet point under the `[Unreleased]` section below. Do not wait until release day.

---

## [Unreleased]

### Added
- 

### Changed
- 

### Deprecated
- 

### Removed
- 

### Fixed
- 

### Security
- 

---

## [1.1.0+1] - 2026-12-01

### Added
- **Inline Quantity Controls on Product Detail:** Adding a meal turns the bottom bar into an in-place stepper (`−` count `+`), so portions can be adjusted without leaving the page or dismissing a modal.
- **Direct Basket Button:** A quick action beside the stepper opens the basket in one tap, localized as `Basket` / `O'tish` / `Корзина`.

### Changed
- **Theme-Aware Product Detail Bar:** The bottom bar is styled from `AppColors` tokens (`primary`, `primarySoft`, `surfaceAlt`) so it reads correctly in both light and dark mode.

### Fixed

### Security

---

## [1.0.0+1] - YYYY-MM-DD

### Added
- **Authentication:** Sign-up and login flows supporting multiple auth methods and session install guards.
- **Home & Discovery:** Meal and product browsing grid with category filtering, search, and promotional banners.
- **Cart & Checkout:** Basket management, quantity steppers, saved delivery addresses, map location picker, and order confirmation flow.
- **Order Tracking:** Active order status tracking and order detail views.
- **Favorites & Profile:** Saved favorite items, personal info management, localization support, and light/dark theme switching.
- **Backend & Infrastructure:** Firebase integration, Firestore security rules, and GitHub Actions CI pipeline.

### Security
- Enforced Firestore access rules (`firestore.rules`) and Gitleaks secret scanning (`.gitleaks.toml`).

---

## Release Checklist (For Maintainers)

Before tagging a new release, complete the following steps:

1. **Bump Version:** Update `version: X.Y.Z+N` in `pubspec.yaml` (ensure the `+N` build number increments for Android Play Console and iOS App Store Connect).
2. **Promote Unreleased Changes:** Move items from `## [Unreleased]` into a new `## [X.Y.Z+N] - YYYY-MM-DD` heading and leave an empty `## [Unreleased]` section at the top.
3. **Verify Quality Gates:** Ensure `flutter analyze` (`analysis_options.yaml`) and `flutter test` (`test/`) pass cleanly in CI.
4. **Check Firebase & Rules:** Confirm any changes to `firestore.rules` or `firebase.json` are deployed alongside the client release.
5. **Tag & Publish:** Create a git tag matching the version (`git tag vX.Y.Z`) and paste the corresponding changelog section into the GitHub Release notes.

<!-- Version Comparison Links (Update with your repository URL) -->
[Unreleased]: https://github.com/lobarashurova/MP_Project/compare/v1.1.0...HEAD
[1.1.0+1]: https://github.com/lobarashurova/MP_Project/compare/v1.0.0...v1.1.0
[1.0.0+1]: https://github.com/lobarashurova/MP_Project/releases/tag/v1.0.0

