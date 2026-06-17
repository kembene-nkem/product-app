# IBITest

A SwiftUI iOS product catalogue app with full authentication, local persistence, and CRUD support.

---

## Features

- **Authentication** — email/password login with optional Face ID / Touch ID
- **Product listing** — paginated list backed by Core Data with network sync
- **Search & filter** — real-time search, filter by category, minimum rating, and favourites
- **Product detail** — image carousel, reviews, price with discount, favouriting
- **CRUD** — create, edit, and delete products; changes persist locally
- **Favourites** — toggle with an undo snackbar on removal
- **Settings** — appearance mode, language preference, biometric toggle, logout

---

## Architecture

MVVM is used throughout the app, with dependency injection via constructors.

Each feature owns a dedicated ViewModel that holds all business logic and state. Views observe the ViewModel and remain as thin as possible.

```
Features/
  Auth/          — LoginView, AuthManager, BiometricAuthService
  Products/      — ProductListView, ProductDetailView, ProductEditSheet
                   ProductListViewModel, ProductRepository
  Settings/      — SettingsView, AppSettings
Utils/
  Networking/    — DefaultNetworkingService, APIRoute
  Storage/       — SimpleStorage (UserDefaults + Keychain behind a single API)
  Form/          — FormManager, FormFieldView, InputTextfield, Validators
```

**Persistence strategy** — Core Data is the single source of truth. On launch, the app reads from the local store and hydrates the UI immediately. A background sync then fetches fresh data from the remote API and upserts it into Core Data. All writes happen on a dedicated background `NSManagedObjectContext`; the main `viewContext` receives changes automatically via `automaticallyMergesChangesFromParent`.

---

## Key Technical Decisions

- **Storage abstraction** — `SimpleStorage` provides a unified API over both `UserDefaults` and Keychain, keeping the call sites identical regardless of the backing store.
- **Form management** — `FormManager` is an `ObservableObject` environment object that owns field values, focus state, and validation, so any view in the hierarchy can drive or inspect form state without prop-drilling.
- **Core Data threading** — reads go through the `viewContext` (main thread, drives the `NSFetchedResultsController`); writes go through a `newBackgroundContext()` with `NSMergeByPropertyObjectTrumpMergePolicy`.
- **Protocol abstraction** — `ProductInfo` and `IdentifiableProductInfo` decouple views from Core Data entities, allowing both `ProductDTO` (network) and `ProductItem` (Core Data) to be displayed by the same views.

---

## Development Approach

This project was built incrementally alongside **Claude Code**. Rather than defining a full specification upfront and delegating the entire implementation, each feature was broken into focused prompts. The output of every prompt was reviewed and validated before moving to the next step.

**Implemented manually:**
- Networking layer (`URLSession` wrapper, `APIRoute`, `NetworkError`)
- Storage abstraction (`SimpleStorage`, `KeychainService`)
- `AuthManager` — credential validation, session persistence, biometric flow
- Core Data stack setup and entity modelling
- Search and filter predicate logic

**Implemented with AI assistance:**
- Login and Settings UI
- Home screen tab navigation shell
- `FormManager` — particularly wiring focus state management across child field views
- `ProductListViewModel` synchronisation layer (remote → Core Data upsert)
- Product detail, edit sheet, and favouriting UI
- Unit test suite

---

## Testing

### Credentials

The app requires a login. Use any of the following test accounts:

| Username | Password |
|---|---|
| sample1@ibi.com | Test123@ |
| sample2@ibi.com | Test123@ |
| sample3@ibi.com | Test123@ |

### Unit Tests

Tests live in `IBITestTests/`. Run them with `Cmd+U` in Xcode or:

```bash
xcodebuild test -scheme IBITest -destination 'platform=iOS Simulator,name=iPhone 16'
```

Coverage includes: `BiometricAuthService`, `DefaultNetworkingService`, `FormManager`, `AuthManager`, `AppSettings`, `ProductRepository`, and `ProductListViewModel`. Networking tests use a `MockURLProtocol` injected via a custom `URLSession` configuration. Core Data tests use an in-memory `NSPersistentContainer`.

---

## Known Limitations & Tradeoffs

- **State in views** — due to time constraints, some state that ideally belongs in the ViewModel ended up managed locally with `@State` in the view.
- **Core Data imports in views** — some views import CoreData directly. The `ProductInfo` / `IdentifiableProductInfo` protocol layer was intended to abstract this fully, but the abstraction was not completed across all views within the available time.
- **Error surfaces** — most async errors are caught and set as a string message on the ViewModel; a more robust implementation would use typed error states with contextual recovery actions.

---

## Requirements

- iOS 17+
- Xcode 16+
