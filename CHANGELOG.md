# Changelog

All notable changes to the Xurmo Food Delivery application will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [1.1.0] - 2026-12-01

### Added
- **Inline Quantity Controls on Product Detail Screen**: When a meal is added to the basket, the bottom bar dynamically transitions to show an in-place quantity stepper (`−` `count` `+`), letting users easily adjust portions without leaving the page or facing popup modal interruptions.
- **Direct Basket Action Button**: Added a dedicated quick-action button right alongside the quantity stepper so users can view their basket with a single tap (`Basket` in English, `O'tish` in Uzbek, `Корзина` in Russian).
- **Multilingual Localization Strings**: Added short, natural translations for the basket button (`go_to_basket`) across English, Uzbek, and Russian.

### Improved
- **Theme-Aware UI**: Styled the product detail bottom bar using dynamic `AppColors` tokens (`primary`, `primarySoft`, `surfaceAlt`), guaranteeing seamless presentation in both Light and Dark modes.
- **Automated Test Coverage**: Updated test suites in `test/product_detail_page_test.dart` to verify inline quantity stepping, cart notifications, and direct basket navigation.

---

## [1.0.0] - 2026-11-20

### Added
- **Initial Release**: Production-ready food delivery mobile app built with Flutter & Firebase.
- **Meal Browsing & Search**: Real-time meal searching, category filtering, and daily specials banner.
- **Basket & Persistence**: Local Hive storage for cart items, automated delivery fee and promo discount calculations.
- **Order Management & Tracking**: Real-time Firestore order placement, order status tracking, and saved delivery addresses.
- **User Authentication**: Firebase Auth sign-up, sign-in, and guest browsing modes.
- **Localization & Dark Mode**: Full Uzbek, English, and Russian localization table (`AppStrings`) and dark/light theme switching (`ThemeProvider`).
