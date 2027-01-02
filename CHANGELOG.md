# Changelog

## 2.4.0

### Added
- **Trap menu:** a third radial menu, with Freezing, Frost, Immolation and Explosive Trap. Get its button on the Radial menus page in the options. Like the other menus, it works in combat and greys out traps you don't have enough mana for.
- **Cooldowns:** every spell in the radial menus shows its cooldown, with the time left. This updates while the ring is open, even in combat.

## 2.3.2

### Changed
- Spells in the radial menus are greyed out while you don't have enough mana to cast them. This updates while the ring is open, even in combat.

## 2.3.1

### Added
- You can change the text of every on-screen warning on the Ammo and Aspects pages in the options. The default texts are the same as before. Words like `{count}` and `{aspect}` are filled in for you, and pressing Enter shows how the warning will look.

### Changed
- The aspect menu's action button shows the icon of the aspect you have on, and changes when you swap, even in combat. With no aspect on, it shows Aspect of the Hawk.
- When Cheetah or Pack is auto-cancelled, the first warning names the aspect that was removed, for example "ASPECT OF THE PACK REMOVED - SET A NEW ASPECT". After that, the normal "NO ASPECT ACTIVE!" warning repeats until you turn an aspect on.

## 2.3.0

### Added
- **Radial menus:** one action button opens a ring with all your aspects, and another opens your pet spells (Call, Mend, Revive, Dismiss, Feed, Tame and more). Get the buttons on the new Radial menus page in the options.

### Fixed
- After Cheetah or Pack is auto-cancelled, the normal no-aspect warning sounds and repeats until you turn an aspect on. Since 2.1.2 you only got one small reminder.

## 2.2.1

### Added
- The main options page shows the version number and has a **Copy link** button for the GitHub page.
- A **Print status** button and a list of commands on the main options page.
- `/ght status` prints the addon version, so bug reports include it.

## 2.2.0

### Added
- **Repeat when combat starts** on the Ammo page: repeats the low ammo warning every time you enter combat while still low. Off by default.

## 2.1.3

A clean-up release after a full review of the code.

### Fixed
- Warnings no longer get lost when two happen at once. The second one now waits its turn, so an ammo alarm no longer hides the message that Cheetah or Pack was cancelled.
- The Growl / Cower button now swaps in combat even if the fight started with both or neither on autocast.
- The Growl / Cower button now works while you hold Shift, Ctrl or Alt.
- "OUT OF AMMO!" shows as soon as you run out, instead of waiting for the next repeat of the critical alarm.
- Ammo and "Cheetah / Pack is still on" warnings disappear as soon as you fix the problem.
- Dragging a slider no longer sets off alarms or cancels Cheetah or Pack before you settle on a number.
- Casting an aspect just as a fight starts no longer sets off a false no-aspect alarm.
- If the game refuses the auto-cancel, you're reminded again the next time Plainsrunning builds up, and cancelling the aspect yourself is no longer reported as the addon's doing.
- Turning on the no-aspect warning after an auto-cancel now works straight away.
- `/ght hawk id` only accepts real spell IDs and shows the spell's name. The hawk commands also ignore capital letters and extra spaces.
- **Test warnings** stays silent when ammo sounds are off.
- Long warnings wrap onto a second line instead of running off the screen.

### Changed
- New ammo warnings wait until you've landed or revived, the same as repeats already did.
- The Growl / Cower button acts when you release the mouse button, whatever your "cast on key down" setting.
- The README and options explain when the no-aspect warning stays quiet, and what to do with a pet you call mid-fight.
- Releases can only be made from `main`.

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
