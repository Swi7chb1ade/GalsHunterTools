<div align="center">

# 🏹 Gal's Hunter Tools

**Hawks, ammo, aspects and pet autocast, all in one lightweight hunter addon for WoW Forever.**

![Version](https://img.shields.io/badge/version-2.4.0-2ea44f?style=for-the-badge)
![WoW Forever](https://img.shields.io/badge/WoW_Forever-1.60.1-f8b700?style=for-the-badge)
![Class](https://img.shields.io/badge/class-Hunter-aad372?style=for-the-badge)
![Lua](https://img.shields.io/badge/Lua-5.1-2c2d72?style=for-the-badge&logo=lua&logoColor=white)
[![Controller friendly](https://img.shields.io/badge/controller-friendly-8957e5?style=for-the-badge)](#-controller-friendly)
[![License](https://img.shields.io/badge/license-MIT_+_Commons_Clause-blue?style=for-the-badge)](LICENSE)

[Features](#-features) • [Controller](#-controller-friendly) • [Installation](#-installation) • [Options](#%EF%B8%8F-options) • [Commands](#-commands) • [Limitations](#-limitations)

</div>

---

## ✨ Features

Every feature has its own on/off toggle.

| | Feature | What it does |
|:---:|---|---|
| 🦅 | **Hawk counter** | Shows how many Summon Hawk hawks are active, right on the action button. |
| 🎯 | **Ammo counter** | Shows your remaining ammo, with a soft warning when it's low and a loud, repeating alarm when it's critical. |
| ⚠️ | **No-aspect warning** | Flashes a large warning until you turn an aspect on. |
| 🐆 | **Cheetah / Pack auto-cancel** | Drops the aspect out of combat once Plainsrunning is just as fast (15 stacks by default). A warning names the aspect it removed, then the no-aspect warning repeats until you turn another one on. |
| 🚨 | **Travel aspect alert** | Warns you if Cheetah or Pack is still on as you enter combat. |
| 🐻 | **Growl / Cower button** | Shows which one your pet has on autocast and swaps them with one click, even in combat. |
| 🧭 | **Radial menus** | One action button opens a ring with all your aspects and shows the icon of the one you have on. Others open your pet spells and your traps. They work in combat too. |

**Also included**

- 🔊 Each warning has its own sound, chosen from 20 options (including silent).
- ✏️ You can change the text of every on-screen warning.
- 🖱️ You can move every on-screen frame.

---

## 🎮 Controller friendly

Gal's Hunter Tools works with the game's **controller UI**, whether you play on a PC, laptop or handheld device. There's nothing to set up.

- **Hawk count on the controller bars.** It appears on whichever controller button holds Summon Hawk.
- **Switch any time.** Swap between the controller UI and the keyboard and mouse UI whenever you like.
- **Hands-free warnings.** Ammo and aspect warnings need no button presses, and you can move them to suit your screen.

> [!TIP]
> The Growl / Cower button is on-screen, so with a controller you press it with the cursor, a trackpad or a touchscreen.

---

## 📦 Installation

1. Download [**GalsHunterTools.zip**](https://github.com/Swi7chb1ade/GalsHunterTools/releases/latest/download/GalsHunterTools.zip) from the latest release.
2. Extract it. You'll get a single folder called `GalsHunterTools`.
3. Move that folder into the `Interface\AddOns` folder of your WoW Forever installation:

   ```text
   Interface
   └── AddOns
       └── GalsHunterTools
           ├── GalsHunterTools.toc
           ├── Core.lua
           └── ...
   ```

4. Restart the game.

---

## ⚙️ Options

Open **Options → AddOns → Gal's Hunter Tools**, or type `/ght`.

| Page | Settings |
|---|---|
| **Main page** | Move frames, reset positions, test the warnings, see the version, copy the GitHub link, print the status, list of commands |
| **Hawk** | Show or hide the hawk count |
| **Ammo** | Low and critical amounts, repeat the low warning when combat starts, alarm repeat time, a message and sound for each |
| **Aspects** | No-aspect warning, combat-only mode, auto-cancel stack count, combat alert, messages, sounds |
| **Pet** | Show or hide the Growl / Cower button |
| **Radial menus** | Get the action bar buttons, open at the cursor or in a fixed place |

<details>
<summary><b>Default values</b></summary>

<br>

| Setting | Default |
|---|---|
| Low ammo warning | 400, once (repeating when combat starts is off) |
| Critical ammo alarm | 100, repeating every 30 seconds |
| No-aspect warning | Repeats every 10 seconds, in and out of combat |
| Auto-cancel Cheetah / Pack | 15 Plainsrunning stacks (set 17 or 18 if you have 1 or 2 points in Pathfinding) |

</details>

### 🐾 Growl / Cower button

| Click | Result |
|---|---|
| **Left-click** | Swaps Growl and Cower |
| **Right-click** | Turns Growl on and Cower off |

### 🧭 Radial menus

1. Open the **Radial menus** page in the options and click **Get button** for the aspect, pet or trap menu.
2. Click an action bar slot to place it. It's a normal macro, so you can move it or give it a key like any other button.
3. Press it to open the ring, then click a spell to cast it. Spells you don't have enough mana for are greyed out, and spells on cooldown show the time left. Press it again, or press Escape, to close the ring.

Only spells you've learned are shown. The pet menu has Call Pet, Mend Pet, Revive Pet, Dismiss Pet, Feed Pet, Tame Beast, Beast Lore, Beast Training and Eyes of the Beast. The trap menu has Freezing Trap, Frost Trap, Immolation Trap and Explosive Trap.

With a controller, turn off **Open at the mouse cursor** so the ring always opens in the same place. You choose a spell with the cursor, a trackpad or a touchscreen.

---

## 💬 Commands

| Command | Action |
|---|---|
| `/ght` | Open the options |
| `/ght move` | Unlock or lock the frames |
| `/ght reset` | Reset frame positions |
| `/ght test` | Show the soft and loud warnings |
| `/ght status` | Print the version and aspect, ammo and pet status (useful for bug reports) |
| `/ght hawk test` | Simulate a summoned hawk |
| `/ght hawk debug` | Print the spell ID of each spell you cast |
| `/ght hawk id <spellID>` | Track a specific spell ID (one rank only); leave the ID out to go back to matching by name |
| `/ght help` | List the commands |

---

## 📌 Limitations

- **English client only.** Spells are matched by their English names.
- **Auto-cancel only works out of combat.** If the game refuses it, you get a reminder to cancel the aspect yourself.
- **Hidden buffs.** The game hides your buffs from addons while you're in combat. The addon then relies on your last known aspect and your own casts, so it can't tell if you cancel an aspect mid-fight.
- **Hawk count is timed.** Addons can't read the combat log in WoW Forever, so hawks are counted from your casts and their 18-second duration. A hawk you dismiss early by right-clicking its icon stays in the count until its time is up.
- **Hawks and `/reload`.** Reloading the UI clears the hawk count, even if your hawks are still out.
- **Pets called mid-fight.** The game won't let an addon adjust the Growl / Cower button during combat. If you call a different pet in a fight, or change its autocast on the pet bar, use right-click to be sure Growl is on.
- **Pop-out spell menus.** The hawk count shows only when Summon Hawk sits directly on an action button.

---

## 🐛 Reporting a bug

Please open an issue and include:

- what you expected and what happened
- the output of `/ght status`
- whether you use the keyboard and mouse UI or the controller UI

---

## 🤖 AI disclaimer

This addon's code and documentation were written with the help of AI (Anthropic's Claude), directed by a human hunter. It may contain mistakes, so please [report anything that looks wrong](https://github.com/Swi7chb1ade/GalsHunterTools/issues). All of the code is here for you to read before you install it.

---

## 📜 License

**Free to use, change and share. Not for sale.**

Do whatever you like with the code, including making your own version, as long as you don't sell it and you keep the license notice. The full terms are in [LICENSE](LICENSE) (MIT with the Commons Clause).

---

<div align="center">

*Gal's Hunter Tools is a fan-made addon and is not affiliated with or endorsed by Blizzard Entertainment.*

**Happy hunting!** 🏹

</div>
