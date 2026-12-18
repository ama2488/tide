# Daily Check-in Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: superpowers:executing-plans.

**Goal:** A quiet home line opening a sheet of feeling words; the sip pick answers; entries are stored and backed up; onboarding mentions it.

**Spec:** `docs/superpowers/specs/2026-12-18-daily-check-in-design.md`

**Global constraints:** SwiftUI, iOS 17. No Swift toolchain here: code is written without compiling; tests run by the person (⌘U). Voice: lowercase, plain.

## Tasks

1. **Model** — `Tide/Model/CheckIn.swift`: `enum Feeling` (the 11 words, `word`, `needs`), `struct CheckIn: Codable` (day, feelings, cycleDay), `func CheckIn.bestSip(for:in:fallback:)`. Tests in `TideTests/CheckInTests.swift`: needs matching, best sip wins, ties keep order, "feeling good" or no match returns nil, line text.
2. **Store** — `CycleStore`: `checkIns` persisted under `tide.checkIns`; `checkIn(on:)`, `saveCheckIn(_:on:cycleDay:)` (replaces that day; empty removes); `reset()` clears; `Backup` gains `checkIns` (tolerant), `makeBackup`/`restore`. Tests: one entry per day, empty removes, survives reopening, backup round-trip, old backup without the key loads.
3. **UI** — `Tide/Views/CheckInSheet.swift`; home line in `TodayView.overview`; `TodaySheet.checkIn`; sip swatch uses the matched pick with note "for how you feel today".
4. **Onboarding** — one line on the welcome screen.
