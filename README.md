# Yarntown: Textile Tycoon

A miniature 3D textile-mill tycoon for Android: unload cotton bales with a forklift, feed the bale opener and grow the mill all the way to yarn bobbins shipped by truck.
Made with Godot 4.8 by FrostCore Games. (v1 was "Bale Opener 3D".)

**Download the Android APK (v2.0):** https://github.com/Micky9889900/bale-opener-3d/releases/download/v2.0/Yarntown-v2.0.apk

![Level map](docs/v2-map.png)
![Mill](docs/v2-mill.png)

## What's in v2
- 60 shifts on a scrolling level map with stars, a boss shift every 10 levels and new mill stations that unlock as you go (Opening & Cleaning, Mixing & Blending, Carding, Draw Frame, Ring, Rotor and Air-Jet Spinning, then a yarn dock and truck).
- Upgrade shop (forklift, lift, double forks, tower power, slots, truck, quota and coin bonuses), staff you hire for idle and offline income, and a style shop with forklift skins, outfits and themes.
- 7-day login bonus, lucky spin, daily special shift, missions, achievements and a 30-tier free Mill Pass.
- Chaos events (rush orders, early trucks, breakdowns, fire alarms, VIP visits), combos, mini-jobs at each station.
- Leaderboard with AI rivals and personal bests, plus a 2-player split-screen versus race on one phone.
- Juice: coin bursts, confetti, screen shake, music, sounds and haptics. The first shift is a tutorial you can't fail.
- Ads (AdMob through the Poing Godot plugin, with UMP consent): banner on menus only, interstitials between shifts (at most one per 60 s, none in the first 2 shifts), opt-in rewarded videos, a rewarded-interstitial bonus offer, a native ad on results and shop, and an app-open ad. All ad IDs live in `scripts/config.gd`; the build uses Google's test IDs.

## Build
- Godot 4.8 with Android export templates and the Android build template (`android/` is not committed, install it from Project > Install Android Build Template).
- The Poing AdMob plugin files are in `addons/admob` (iOS libs and downloads are not committed).
- Headless tests: `godot --headless --path . -- --autotest`.
- The release keystore is never committed.

Font: Lilita One (SIL Open Font License, see fonts/OFL.txt). All 3D models are built in code; sounds and music are generated.
