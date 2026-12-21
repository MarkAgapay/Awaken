<p align="center">
  <img src="store_assets/awaken_app_icon_1024.png" alt="Awaken App Icon" width="110" />
</p>

<h1 align="center">AWAKEN</h1>

<p align="center">
  <strong>Improve yourself. Challenge yourself. See yourself become better.</strong>
</p>

<p align="center">
  An anime-inspired personal progression RPG that turns real-life habits, tasks, and timed challenges into XP, ranks, glowing auras, and unlockable sanctuary realms — 100% offline and private on your device.
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Platform-Android%20%7C%20iOS-00E5FF?style=for-the-badge&logo=flutter&logoColor=white&labelColor=091328" alt="Flutter Android & iOS" />
  <img src="https://img.shields.io/badge/Offline--First-100%25%20Local-22D3A6?style=for-the-badge&labelColor=091328" alt="100% Offline" />
  <img src="https://img.shields.io/badge/Release-v1.0.0-F5B841?style=for-the-badge&labelColor=091328" alt="Release v1.0.0" />
</p>

---

## Showcase

<p align="center">
  <img src="store_assets/promo_1_improve_yourself.png" alt="Improve Yourself" width="270" />
  <img src="store_assets/promo_2_challenge_yourself.png" alt="Challenge Yourself" width="270" />
  <img src="store_assets/promo_3_see_yourself_become_better.png" alt="See Yourself Become Better" width="270" />
</p>

<p align="center">
  <img src="store_assets/promo_4_unlock_realms_and_auras.png" alt="Evolve Your Character" width="270" />
  <img src="store_assets/promo_5_track_every_stat.png" alt="Balance Every Stat" width="270" />
</p>

---

## Key Features

### Improve Yourself
- **5 Customizable Core Attributes:** Level up **Strength, Intelligence, Discipline, Soul, and Achievement** — customize names, icons, and accent colors to match your life.
- **Tasks, Habits & Focus Chamber:** Track one-off tasks, daily/recurring/quantity-based habits, or lock in with the built-in Focus timer to acquire XP.
- **Daily Directives:** Optional daily objectives with a Full-Clear bonus and zero penalties for missed days.

### Challenge Yourself
- **Voluntary 3-Slot Challenge Board:** Take on timed Ascension (`+1 Level`), Mastery (`+XP`), and **Growth Edge** challenges tailored to your most under-trained attribute.
- **Real Rewards & Real Stakes:** Clear challenges for bonus XP and instant slot replenishment; failing or forfeiting applies XP deduction, Attribute Fatigue, and Fractured Aura.
- **3-Day Cooldown Reroll:** Refresh unaccepted offers when a board doesn't fit your week without losing the push to grow.

### See Yourself Become Better
- **Rank Ascension Ladder:** Climb from **E-Rank Awakened** to **S-Rank Sovereign** on a live anatomical character stage that reacts to every stat.
- **12 Atmospheric Sanctuary Realms:** 6 free starters (*Awakening Void, Quiet Forest, Study Room, Iron Gym, Stone Courtyard, City Overlook*) plus 6 unlockable realms (*Moonlit Waterfall, Midnight Library, Shadow Dojo, Rainy Shrine, Hall of Honors, Astral Sovereign Spire*) with scene-matched ambient particles.
- **Auras & Tiered Titles:** Unlock purely cosmetic character auras and milestone titles (*Starter → Forged → Ascendant → Sovereign*).
- **Status Radar, Analytics & System Chronicle:** Inspect your 5-axis Attribute Resonance radar, 7-day XP chart, habit streaks, and complete event history.
- **100% Offline & Portable:** All progression stays locally on your device, with local reminder notifications and full JSON backup/restore built in.

---

## Download (Android)

1. Open the [**Releases**](../../releases) page of this repository.
2. Download the latest **`Awaken-v1.0.0.apk`** (or `app-release.apk`) onto your Android device.
3. Tap the downloaded APK to install *(allow **Install unknown apps** for your browser or file manager if prompted)*.

---

## Build From Source

Requires [Flutter](https://docs.flutter.dev/get-started/install) (`Dart SDK ^3.13.1`).

```bash
flutter pub get
flutter test
flutter build apk --release
```

The compiled release APK will be generated at:
```text
build/app/outputs/flutter-apk/app-release.apk
```
