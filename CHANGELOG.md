# Changelog

## 2.1.2

Thanks to [Kile-Thomson](https://github.com/Kile-Thomson) for the fixes in this release.

### Fixed
- The no-aspect alarm no longer goes off after a `/reload` in combat when you have an aspect on.
- When the addon cancels Cheetah or Pack for you, you get a small reminder to turn another aspect on instead of the loud no-aspect alarm. The alarm still sounds if you start a fight with no aspect.
- Left-clicking the Growl / Cower button no longer turns Growl off on a pet that doesn't know Cower.
- The Growl / Cower button can now swap both ways on a pet you call in the middle of a fight.
- Dismiss Pet now clears the hawk count, because your hawks leave with your pet.
- A mistyped spell ID in `/ght hawk id` no longer wipes the one you had saved.
- Warnings now show in front of the options window.

### Changed
- The critical ammo alarm stops repeating on flight paths and picks up again when you land.
- The options and README now give the right auto-cancel stacks for the Pathfinding talent: 17 with one point, 18 with two.
- The README is clearer about buffs being hidden in combat and how hawks are counted.
- Releases now stop if a Lua file has a syntax error or the version number was already used.

## 2.1.1

### Added
- The addon now has its own icon in the game's AddOns list.
- AI disclaimer in the README.
- This changelog, which is also used for the release notes.

### Changed
- Releases are now made by hand instead of on every change, so each one is worth downloading.

## 2.1.0

### Added
- Separate Hawk, Ammo, Aspects and Pet pages in the options.
- A choice of 20 sounds (including silent) for each warning, with a button to preview them.

## 2.0.1

### Fixed
- The hawk counter now shows on the console / handheld action bars.

## 2.0.0

### Added
- Ammo counter with separate low and critical alarms.
- Warning when you have no aspect active.
- Automatic Cheetah / Pack cancel once Plainsrunning is as fast.
- Warning when you enter combat with Cheetah or Pack still on.
- Growl / Cower button that shows and swaps your pet's autocast.
- Options panel under Options > AddOns.
