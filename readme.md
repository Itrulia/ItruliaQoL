# Itrulia QoL

My old WeakAuras, collected into a standalone addon.

## Features

Combat related:
- Display an out of melee indicator for melee specs
- Display an indicator to show where your player model is (disabled by default)
- Notify you when someone in your party/raid has died
- Notify you when your pet is on passive or missing
- Notify you when you are out of movement abilities or Time Spiral is active
- Notify you when your focus casts something interruptible and your kick is ready
- Notify you when you enter and leave combat
- Create a mouseover/target focus macro that also sets a raid marker
- Display a combat timer (disabled by default)
- Display if you are currently stealthed (disabled by default)
- Display if you are in the correct druid form or warrior stance (disabled by default)
- Display a reminder while your death knight weapons carry a runeforge your build does not want (disabled by default)
- Display a ring counting down the defensive you have active, colored by how big it is, including the ones other people cast on you (disabled by default)
- Display a reminder to press your self dispel while you carry a debuff it can remove, covering class dispels, Feign Death with Emergency Salve on hunters, Singe Magic on warlocks, and the dwarf racials (disabled by default)
- Display healer mana (disabled by default)
- Display if you are missing a target (disabled by default)
- Display a reminder when your potion is ready (disabled by default)
- Display a reminder when you need to repair (disabled by default)
- Highlight raid frames when someone asks for a summon (disabled by default)
- Disable release unless you hold down control (disabled by default)

Non combat related:
- Turn your Mythic+ season best dungeons into clickable teleport buttons
- List every keystone in your group on a movable button. You set the group title yourself, since only Blizzard's group finder can write it (disabled by default)
- Make the cooldown manager accessible via `/cd`, `/cdm` or `/wa`
- Automatically accept role checks when you sign up to a group
- Remind you which Mythic+ group you joined
- Automatically set your dungeon and raid difficulty when leaving an instance or reaching max level (disabled by default)
- Replace the Blizzard raid frame manager with a movable bar of group actions and your own pull timers (disabled by default)
- Display a circle around your cursor (disabled by default)
- Display a dragonriding bar (disabled by default)
- WoW Forever only: delete the items you put into categories from your bags, always or once bag space runs low, right away or after asking. Waylaid Crates come set up for deletion (disabled by default)
- WoW Forever only: a bar of your trinkets, or any other slots you pick, with a flyout to swap in bag items, cooldowns on every icon and a blacklist or whitelist. Swaps picked in combat happen once it ends (disabled by default)

Integrations into UI suites:
- EllesmereUI (Unlocker & Settings)
- ElvUI (Movers & Settings)

Modules can be enabled and disabled at will.

## Configure

- If ElvUI is enabled, the addon configuration is in the ElvUI options
- If EllesmereUI is enabled, the addon configuration is in the EllesmereUI options
- Otherwise, find it in Esc -> Options -> AddOns -> Itrulia QoL

You can also use the slash command `/itrulia`, which takes you to the right place.

You can also ask for a specific panel:

- `/itrulia elvui`: the ElvUI options
- `/itrulia eui`: the EllesmereUI options
- `/itrulia standalone`: the standalone options

If the requested UI isn't installed, the standalone options open instead.

## AI Use

The logo is AI generated, because nearly every new addon on CurseForge has an AI generated icon and I wanted to honor the trend.
If you're an artist who wants to make me one as a **paid** commission, hit me up.


The code uses AI in a limited way: porting Ace3 configs to EllesmereUI, the EllesmereUI integration, spell checking and writing documentation. I check and approve all code before it gets committed.