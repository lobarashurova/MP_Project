# Changelog

All notable changes to Xurmo are recorded here.

The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and the project uses [Semantic Versioning](https://semver.org/spec/v2.0.0.html).
Headings carry the full Flutter version string — `1.1.0+1` is marketing version
`1.1.0`, build number `1` — because that pair is what ships in the APK and the
IPA.

## Unreleased

## 1.1.0+5 — 2026-12-01

### Changed

- The dish detail page is redesigned. The photo is taller, stretches on
  overscroll and sits under a soft top scrim, with round back and favorite
  buttons floating over it; the content rises over the photo as a rounded
  sheet. Category, region and rating show as pills under the name, the price
  sits in a tinted tag, and sections get an accent bar, with an ingredient
  count beside "Ingredients". Ingredient chips are rounded with a check mark.
- The detail page's bar collapses into a plain toolbar that shows the dish
  name, and the status bar icons switch from light to dark to match.
- "Add to Basket" is a gradient button with a basket icon, and once the dish
  is in the basket a quantity stepper appears beside it.

### Added

- The dish can be added to or removed from favorites from the detail page.

## 1.1.0+1 — 2026-12-01

### Fixed

- The home screen no longer scrolls itself on load. `CategoryBar` centred its
  selected chip with `Scrollable.ensureVisible`, which scrolls *every*
  enclosing scrollable — including the vertical `ScrollablePositionedList` the
  bar lives in — so asking for `alignment: 0.5` dragged the chip to mid-page
  and pulled the greeting and avatar off the top of the screen. The bar now
  centres through its own `ScrollPosition`, which never walks the ancestor
  chain.
- The settings sheets no longer show two drag handles. `bottomSheetTheme` turns
  a handle on globally, and the pickers paint their own inside a rounded card
  on a transparent wrapper, so the themed one floated loose above it. Both
  sheets now opt out.

### Changed

- The profile header fills the status bar. The page drops its `SafeArea` and
  the header adds the inset to its own top padding, so the brand gradient
  paints edge to edge instead of leaving a white band above it; the status bar
  icons switch to light to stay legible on the orange.
- The language and font-size pickers share one `_OptionSheet` shell: a floating
  rounded card with a drag handle and title, holding tinted, badged rows that
  show the current selection and fire selection haptics. Each language row
  carries its code, its name in its own language, and its English name.
- `CategoryBar` owns its scroll controller instead of receiving one. The home
  page renders the bar twice — inline and as the sticky overlay — and
  `ScrollablePositionedList` builds its items twice while animating, so a
  shared controller attached to several lists at once and tripped Flutter's
  "attached to multiple scroll views" assertion.

## 1.0.0+1 — 2025-12-01

First release: a Flutter food-ordering app for an Uzbek market, with a Firebase
backend and prices in sum.

### Added

- Browse the menu by category, with a featured banner, promo discounts, local
  search across loaded meals, and a detail page per dish.
- Favorites, a cart, checkout, and order history with status that advances over
  time.
- Email and phone registration and login, password reset, and sign-out that
  survives a reinstall.
- Delivery addresses chosen on a Yandex map, with saved addresses.
- A profile tab with personal information, dark mode, language (English,
  Russian, Uzbek), and font size, all persisted between launches.
- Offline support: cached meals stay on screen with a notice when a refresh
  fails.
- A CI workflow that scans for secrets and builds a signed release APK on
  JDK 21.

### Security

- Firestore rules validate new orders rather than trusting the client.
