# LibLeaveItOut-1.0

[![CI](https://github.com/Langmans/LibLeaveItOut-1.0/actions/workflows/ci.yml/badge.svg)](https://github.com/Langmans/LibLeaveItOut-1.0/actions/workflows/ci.yml)
![Coverage](https://img.shields.io/badge/coverage-100%25-brightgreen)
![WoW: Forever](https://img.shields.io/badge/WoW-Forever%20%2816001%29-c79c6e)
[![License: MIT](https://img.shields.io/badge/license-MIT-yellow)](https://github.com/Langmans/LibLeaveItOut-1.0/blob/main/LICENSE)

Your addon shows a buff in its own way, and [ElvUI](https://github.com/tukui-org/ElvUI)'s aura bars show it once more.
This library **leaves it out there**, and puts everything back when the player switches that off.

> [!NOTE]
> **Inspiration:** Soakbar and Lightsworn's Combat Tracker. Both had an option for this with nearly the same code, and
> with both on, each took the other's list for the player's own.

## How it works

ElvUI's aura bars of the player have filter groups, and each group has a list of spells to block.

- Every group that is on gets a list of the library's, `Shown elsewhere 1` and so on: what its own list blocked, plus the
  buffs of **every** addon that asked. ElvUI's lists stay as they are.
- What a group had is kept in your addon's saved data, per ElvUI profile. The last addon to go gives it back, unless
  the player picked another list since.
- ElvUI's frame is protected in a fight, so a change then waits for the end of it.
- Without ElvUI, with its unit frames off, or on Classic Era, whose ElvUI filters another way, it does nothing.

## Using it

```lua
local list = LibStub("LibLeaveItOut-1.0"):New({
    -- A table of your saved data, shared by all characters.
    saved = function()
        return db.global.auraBars
    end,
    -- The buffs you show, by spell.
    spells = function(spells)
        spells[17] = true
    end,
})

-- Once you show them, and each time they change.
list:Update()
```

The option for the player, in AceConfig:

```lua
auraBars = {
    type = "toggle",
    name = "Hide them on ElvUI's aura bars",
    hidden = function() return not list:IsThere() end,
    get = function() return list:IsOn() end,
    set = function(_, on) list:Set(on) end,
}
```

| Call | Does |
|---|---|
| `list:Update()` | your addon shows its buffs, or they changed. ElvUI is only set up again when something did |
| `list:Rest()` | your addon shows nothing for now, so ElvUI does again. The option stays on for the next `Update` |
| `list:Set(on)` | switches the option, for the ElvUI profile in use |
| `list:IsOn()` | whether it is on, for the ElvUI profile in use |
| `list:IsThere()` | whether the player has such bars at all |

- Put `ElvUI` in your `.toc`'s `OptionalDeps`, so it loads first.
- Make the list when your addon loads, before `PLAYER_LOGIN`, and call `Update` from then on.
- `was = "MyAddon"` in `New` takes over lists your addon made by itself before, named `MyAddon 1` and so on.

## Embedding

In `.pkgmeta`:

```yaml
externals:
  Libs/LibLeaveItOut-1.0:
    url: https://github.com/Langmans/LibLeaveItOut-1.0.git
    tag: 1
```

and include `Libs\LibLeaveItOut-1.0\lib.xml` after LibStub. The `.toc` also lets it
load on its own, from the AddOns folder.

## Versions

The major version is in the name: a change that breaks the API becomes
`LibLeaveItOut-2.0`. Within it, `MINOR` (in `LibLeaveItOut-1.0.lua`) goes up by one
with every new feature, and a release's tag is the MINOR it ships; CI fails on
another.

## Development

busted and luacov on Lua 5.1, StyLua, WoW Lua LS, all through
`lua tests/check.lua` (`tests\setup-lua.ps1` builds the tools on Windows). Line
and type coverage are held at 100%.

## License

MIT, see [LICENSE](https://github.com/Langmans/LibLeaveItOut-1.0/blob/main/LICENSE).
