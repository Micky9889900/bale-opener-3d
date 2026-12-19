class_name AdManager
extends Node
## Safe AdMob wrapper (Poing Studios godot-admob). Every call is gated behind UMP
## consent and guarded so a missing plugin / offline device / failed load never crashes.
## On desktop & in tests it runs in STUB mode: rewarded ads grant instantly.

signal reward_granted(tag: String)
signal reward_failed(tag: String)
signal fullscreen_closed

var real := false
var consent_ok := false
var initialized := false
var stub_log: Array[String] = []

var _interstitial: Variant = null
var _rewarded: Variant = null
var _rewarded_inter: Variant = null
var _app_open: Variant = null
var _banner: Variant = null
var _native: Variant = null
var _banner_wanted := true
var banner_visible_now := false
var last_rewarded_time := -999.0
var _native_wanted := false
var _native_corner := 0

var last_fullscreen_time := -1000.0
var last_app_open_time := -1000.0
var showing_fullscreen := false
var _bg_since := -1.0
var _in_bg := false
var _pending_tag := ""
var _earned := false
var launches := 0
var stub_rewarded_ok := true   # tests can set false to simulate no fill

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	real = OS.get_name() == "Android" and Engine.has_singleton("PoingGodotAdMob")
	if real:
		_start_consent()
	else:
		consent_ok = true
		initialized = true

func now_s() -> float:
	return Time.get_ticks_msec() / 1000.0

func _log(s: String) -> void:
	stub_log.append(s)
	if stub_log.size() > 200:
		stub_log.remove_at(0)
	print("[Ads] ", s)

# ---------------- consent + init ----------------
func _start_consent() -> void:
	var req := ConsentRequestParameters.new()
	UserMessagingPlatform.consent_information.update(req, _on_consent_updated, _on_consent_failed)

func _on_consent_updated() -> void:
	var ci = UserMessagingPlatform.consent_information
	if ci.get_is_consent_form_available() and ci.get_consent_status() == ConsentInformation.ConsentStatus.REQUIRED:
		UserMessagingPlatform.load_consent_form(_on_form_loaded, func(_e): _check_consent())
	else:
		_check_consent()

func _on_consent_failed(_e) -> void:
	_check_consent()

func _on_form_loaded(form) -> void:
	form.show(func(_e): _check_consent())

func _check_consent() -> void:
	var st: int = UserMessagingPlatform.consent_information.get_consent_status()
	consent_ok = st == ConsentInformation.ConsentStatus.OBTAINED or st == ConsentInformation.ConsentStatus.NOT_REQUIRED
	if consent_ok and not initialized:
		var l := OnInitializationCompleteListener.new()
		l.on_initialization_complete = func(_s): _on_init()
		MobileAds.initialize(l)

func _on_init() -> void:
	initialized = true
	_load_interstitial()
	_load_rewarded()
	_load_rewarded_inter()
	_load_app_open()
	if _banner_wanted:
		show_banner(true)

func privacy_options_required() -> bool:
	if not real:
		return false
	return UserMessagingPlatform.consent_information.get_privacy_options_requirement_status() == ConsentInformation.PrivacyOptionsRequirementStatus.REQUIRED

func show_privacy_options() -> void:
	if real:
		UserMessagingPlatform.show_privacy_options_form(func(_e): _check_consent())

func can_request() -> bool:
	if not GameConfig.USE_TEST_ADS and not GameConfig.validate_release_ads():
		push_error("[Ads] Release mode enabled with invalid/test AdMob unit IDs!")
		return false
	return real and consent_ok and initialized

# ---------------- loaders ----------------
func _fs_callback(kind: String) -> FullScreenContentCallback:
	var cb := FullScreenContentCallback.new()
	cb.on_ad_showed_full_screen_content = func(): showing_fullscreen = true
	cb.on_ad_dismissed_full_screen_content = func(): _on_fs_closed(kind)
	cb.on_ad_failed_to_show_full_screen_content = func(_e): _on_fs_closed(kind)
	return cb

func _on_fs_closed(kind: String) -> void:
	showing_fullscreen = false
	last_fullscreen_time = now_s()
	if kind == "rewarded" or kind == "rewarded_inter":
		last_rewarded_time = now_s()
	_set_banner_suppressed(false)
	_in_bg = false
	match kind:
		"inter":
			_destroy(_interstitial)
			_interstitial = null
			_load_interstitial()
		"rewarded":
			_destroy(_rewarded)
			_rewarded = null
			_finish_reward()
			_load_rewarded()
		"rinter":
			_destroy(_rewarded_inter)
			_rewarded_inter = null
			_finish_reward()
			_load_rewarded_inter()
		"appopen":
			_destroy(_app_open)
			_app_open = null
			_load_app_open()
	fullscreen_closed.emit()

func _destroy(ad: Variant) -> void:
	if ad != null and is_instance_valid(ad):
		ad.destroy()

func _load_interstitial() -> void:
	if not can_request():
		return
	var cb := InterstitialAdLoadCallback.new()
	cb.on_ad_loaded = func(ad):
		_interstitial = ad
		ad.full_screen_content_callback = _fs_callback("inter")
	cb.on_ad_failed_to_load = func(_e): get_tree().create_timer(10.0).timeout.connect(_load_interstitial)
	InterstitialAdLoader.new().load(GameConfig.AD_INTERSTITIAL, AdRequest.new(), cb)

func _load_rewarded() -> void:
	if not can_request():
		return
	var cb := RewardedAdLoadCallback.new()
	cb.on_ad_loaded = func(ad):
		_rewarded = ad
		ad.full_screen_content_callback = _fs_callback("rewarded")
	cb.on_ad_failed_to_load = func(_e): get_tree().create_timer(10.0).timeout.connect(_load_rewarded)
	RewardedAdLoader.new().load(GameConfig.AD_REWARDED, AdRequest.new(), cb)

func _load_rewarded_inter() -> void:
	if not can_request():
		return
	var cb := RewardedInterstitialAdLoadCallback.new()
	cb.on_ad_loaded = func(ad):
		_rewarded_inter = ad
		ad.full_screen_content_callback = _fs_callback("rinter")
	cb.on_ad_failed_to_load = func(_e): get_tree().create_timer(10.0).timeout.connect(_load_rewarded_inter)
	RewardedInterstitialAdLoader.new().load(GameConfig.AD_REWARDED_INTERSTITIAL, AdRequest.new(), cb)

func _load_app_open() -> void:
	if not can_request():
		return
	var cb := AppOpenAdLoadCallback.new()
	cb.on_ad_loaded = func(ad):
		_app_open = ad
		ad.full_screen_content_callback = _fs_callback("appopen")
	cb.on_ad_failed_to_load = func(_e): get_tree().create_timer(10.0).timeout.connect(_load_app_open)
	AppOpenAdLoader.new().load(GameConfig.AD_APP_OPEN, AdRequest.new(), cb)

# ---------------- public API ----------------
func rewarded_ready() -> bool:
	if not real:
		return true
	return _rewarded != null

func bonus_offer_ready() -> bool:
	if not real:
		return true
	return _rewarded_inter != null

## Rewarded video. Emits reward_granted(tag) only if the user earned it.
func show_rewarded(tag: String) -> void:
	_pending_tag = tag
	_earned = false
	if not real:
		_log("rewarded:" + tag)
		last_rewarded_time = now_s()
		if stub_rewarded_ok:
			reward_granted.emit.call_deferred(tag)
		else:
			reward_failed.emit.call_deferred(tag)
		return
	if _rewarded == null:
		reward_failed.emit(tag)
		_load_rewarded()
		return
	var l := OnUserEarnedRewardListener.new()
	l.on_user_earned_reward = func(_item): _earned = true
	showing_fullscreen = true
	_set_banner_suppressed(true)
	_rewarded.show(l)

func show_bonus_offer(tag: String) -> void:
	_pending_tag = tag
	_earned = false
	if not real:
		_log("rewarded_interstitial:" + tag)
		reward_granted.emit.call_deferred(tag)
		return
	if _rewarded_inter == null:
		reward_failed.emit(tag)
		return
	var l := OnUserEarnedRewardListener.new()
	l.on_user_earned_reward = func(_item): _earned = true
	showing_fullscreen = true
	_set_banner_suppressed(true)
	_rewarded_inter.show(l)

func _finish_reward() -> void:
	var t := _pending_tag
	_pending_tag = ""
	if t == "":
		return
	if _earned:
		reward_granted.emit(t)
	else:
		reward_failed.emit(t)
	_earned = false

## Interstitial between shifts, obeying pacing rules. Returns true if shown.
func maybe_interstitial(level_just_played: int) -> bool:
	if level_just_played < GameConfig.NO_INTERSTITIAL_BEFORE_LEVEL:
		_log("interstitial skipped: level 1")
		return false
	if now_s() - last_rewarded_time < GameConfig.REWARDED_GRACE_SEC:
		_log("interstitial skipped: right after rewarded")
		return false
	if GameConfig.INTERSTITIAL_GAP_SEC > 0.0 and now_s() - last_fullscreen_time < GameConfig.INTERSTITIAL_GAP_SEC:
		_log("interstitial skipped: cooldown")
		return false
	if not real:
		_log("interstitial:shown")
		last_fullscreen_time = now_s()
		return true
	if _interstitial == null:
		_load_interstitial()
		return false
	showing_fullscreen = true
	_set_banner_suppressed(true)
	_interstitial.show()
	return true

func note_rewarded_shown() -> void:
	last_fullscreen_time = now_s()
	last_rewarded_time = now_s()

# ---- banner (menus / level map only) ----
func _set_banner_suppressed(suppressed: bool) -> void:
	if suppressed:
		banner_visible_now = false
		if real and _banner != null:
			_banner.hide()
	else:
		if _banner_wanted:
			show_banner(true)

func show_banner(on: bool) -> void:
	_banner_wanted = on
	if showing_fullscreen and on:
		banner_visible_now = false
		return
	banner_visible_now = on
	if not real:
		_log("banner:" + ("on" if on else "off"))
		return
	if not can_request():
		return
	if on:
		if _banner == null:
			var sz := AdSize.get_current_orientation_anchored_adaptive_banner_ad_size(AdSize.FULL_WIDTH)
			_banner = AdView.new(GameConfig.AD_BANNER, sz, AdPosition.BOTTOM)
			_banner.load_ad(AdRequest.new())
		else:
			_banner.show()
	elif _banner != null:
		_banner.hide()

# ---- native overlay (results / shop) ----
func show_native(on: bool) -> void:
	_native_wanted = on
	if not real:
		_log("native:" + ("on" if on else "off"))
		return
	if not can_request():
		return
	if on:
		if _native != null:
			_native.show()
			return
		var opts := NativeAdOptions.new()
		NativeOverlayAd.load(GameConfig.AD_NATIVE, AdRequest.new(), opts, _on_native_loaded)
	elif _native != null:
		_native.hide()

func _on_native_loaded(ad, err) -> void:
	if err != null or ad == null:
		return
	_native = ad
	var style := NativeTemplateStyle.new()
	style.template_id = NativeTemplateStyle.SMALL
	style.main_background_color = Color(1, 1, 1)
	ad.render_template(style, AdPosition.BOTTOM_RIGHT, AdSize.new(320, 100))
	if not _native_wanted:
		ad.hide()

# ---- app open on return ----
func on_background() -> void:
	if showing_fullscreen:
		return
	_bg_since = now_s()
	_in_bg = true

func on_foreground() -> bool:
	if showing_fullscreen or not _in_bg:
		return false
	var away := now_s() - _bg_since
	_in_bg = false
	if launches < 2:
		return false  # never on very first launch
	if away < GameConfig.APP_OPEN_MIN_BG_SEC:
		return false
	if now_s() - last_app_open_time < GameConfig.APP_OPEN_GAP_SEC:
		return false
	if now_s() - last_fullscreen_time < 20.0:
		return false
	last_app_open_time = now_s()
	if not real:
		_log("appopen:shown")
		return true
	if _app_open == null:
		_load_app_open()
		return false
	showing_fullscreen = true
	_set_banner_suppressed(true)
	_app_open.show()
	return true
