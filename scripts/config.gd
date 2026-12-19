class_name GameConfig
extends RefCounted
## ONE place for branding, privacy URL, and AdMob unit IDs.
## To go live on Google Play:
##   1) Put your real AdMob App ID in project.godot -> [admob] -> general/android/app_id (and set general/android/is_real=true)
##   2) Paste your 6 real Ad Unit IDs into PROD_AD_* below
##   3) Flip USE_TEST_ADS := false (one-line switch!)

const GAME_NAME := "Yarntown: Textile Tycoon"
const LOGO_TOP := "YARNTOWN"
const LOGO_SUB := "TEXTILE TYCOON"
const LAUNCHER_LABEL := "Yarntown"   # also set package/name in export_presets.cfg + application/config/name
const STUDIO := "FrostCore Games"
const VERSION := "2.7.2"
const PRIVACY_URL := "https://micky9889900.github.io/bale-opener-3d/privacy.html"

# --- Release switch: set to false ONLY after filling all 6 PROD_AD_* IDs below ---
const USE_TEST_ADS := false

# Google official Android TEST ad unit IDs (safe for dev/testing; never ship in Play release)
const TEST_AD_BANNER := "ca-app-pub-3940256099942544/9214589741"
const TEST_AD_INTERSTITIAL := "ca-app-pub-3940256099942544/1033173712"
const TEST_AD_REWARDED := "ca-app-pub-3940256099942544/5224354917"
const TEST_AD_REWARDED_INTERSTITIAL := "ca-app-pub-3940256099942544/5354046379"
const TEST_AD_NATIVE := "ca-app-pub-3940256099942544/2247696110"
const TEST_AD_APP_OPEN := "ca-app-pub-3940256099942544/9257395921"

# Production AdMob ad unit IDs (replace before flipping USE_TEST_ADS := false)
const PROD_AD_BANNER := "ca-app-pub-4164264064124693/2289134176"
const PROD_AD_INTERSTITIAL := "ca-app-pub-4164264064124693/2240354096"
const PROD_AD_REWARDED := "ca-app-pub-4164264064124693/5988027415"
const PROD_AD_REWARDED_INTERSTITIAL := "ca-app-pub-4164264064124693/1944840622"
const PROD_AD_NATIVE := "ca-app-pub-4164264064124693/1546898145"
const PROD_AD_APP_OPEN := "ca-app-pub-4164264064124693/6719333778"

const AD_BANNER := TEST_AD_BANNER if USE_TEST_ADS else PROD_AD_BANNER
const AD_INTERSTITIAL := TEST_AD_INTERSTITIAL if USE_TEST_ADS else PROD_AD_INTERSTITIAL
const AD_REWARDED := TEST_AD_REWARDED if USE_TEST_ADS else PROD_AD_REWARDED
const AD_REWARDED_INTERSTITIAL := TEST_AD_REWARDED_INTERSTITIAL if USE_TEST_ADS else PROD_AD_REWARDED_INTERSTITIAL
const AD_NATIVE := TEST_AD_NATIVE if USE_TEST_ADS else PROD_AD_NATIVE
const AD_APP_OPEN := TEST_AD_APP_OPEN if USE_TEST_ADS else PROD_AD_APP_OPEN

static func ad_unit(kind: String) -> String:
	match kind:
		"banner":
			return AD_BANNER
		"interstitial":
			return AD_INTERSTITIAL
		"rewarded":
			return AD_REWARDED
		"rewarded_interstitial":
			return AD_REWARDED_INTERSTITIAL
		"native":
			return AD_NATIVE
		"app_open":
			return AD_APP_OPEN
		_:
			return ""

static func is_valid_prod_id(unit_id: String) -> bool:
	return unit_id.begins_with("ca-app-pub-") and unit_id.contains("/") and not unit_id.contains("3940256099942544") and not unit_id.contains("REPLACE")

static func validate_release_ads() -> bool:
	if USE_TEST_ADS:
		return false
	for k in ["banner", "interstitial", "rewarded", "rewarded_interstitial", "native", "app_open"]:
		if not is_valid_prod_id(ad_unit(k)):
			return false
	return true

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
