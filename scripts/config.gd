class_name GameConfig
extends RefCounted
## ONE place for branding + ad unit IDs. Swap names / real AdMob IDs here.

const GAME_NAME := "Yarntown: Textile Tycoon"
const LOGO_TOP := "YARNTOWN"
const LOGO_SUB := "TEXTILE TYCOON"
const LAUNCHER_LABEL := "Yarntown"   # also set package/name in export_presets.cfg + application/config/name
const STUDIO := "FrostCore Games"
const VERSION := "2.7"

# --- AdMob (Google TEST IDs). Replace with Hamza's real IDs before Play release. ---
# The App ID lives in project.godot: admob/general/android/app_id
const USE_TEST_ADS := true
const AD_BANNER := "ca-app-pub-3940256099942544/9214589741"
const AD_INTERSTITIAL := "ca-app-pub-3940256099942544/1033173712"
const AD_REWARDED := "ca-app-pub-3940256099942544/5224354917"
const AD_REWARDED_INTERSTITIAL := "ca-app-pub-3940256099942544/5354046379"
const AD_NATIVE := "ca-app-pub-3940256099942544/2247696110"
const AD_APP_OPEN := "ca-app-pub-3940256099942544/9257395921"

# --- ad pacing rules ---
const INTERSTITIAL_GAP_SEC := 0.0
const REWARDED_GRACE_SEC := 12.0           # never show interstitial right after a rewarded ad
const NO_INTERSTITIAL_BEFORE_LEVEL := 2     # skip level 1 for new players; show from level 2+
const APP_OPEN_MIN_BG_SEC := 3.0
const APP_OPEN_GAP_SEC := 240.0
const BONUS_OFFER_EVERY := 3               # rewarded interstitial offer every N shifts

# --- economy ---
const MAX_LEVEL := 60
const OFFLINE_CAP_HOURS := 6.0
const START_COINS := 150
const START_GEMS := 10
