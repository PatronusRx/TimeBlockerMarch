# TimeBlock

TimeBlock is a SwiftUI app suite for iPhone and Apple Watch with a shared code module.

## Shared structure

- `Sources/Shared/Models`
- `Sources/Shared/Managers`
- `Sources/Shared/Services`
- `Sources/Shared/Extensions`

## Persistence

- Shared App Group: `group.com.timeblock.app`
- Shared `UserDefaults` suite for activities
- JSON encoding with `synchronize()` after every save

## Current scope

- `Activity` model
- `DualTimerEngine` for count-up and count-down state
- `TimeBlockManager` as the shared source of truth
- `ScheduleView`, `CurrentView`, and `ProfileView`
- `AnalyticsService` for category totals, completion rate, streaks, and daily totals
- No Supabase implementation yet

## Platform targets

- iOS 26.0+
- watchOS 26.0+
