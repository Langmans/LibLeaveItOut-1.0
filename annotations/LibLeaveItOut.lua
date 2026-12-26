---@meta
-- Editor-only types for the library and for the parts of ElvUI it reads, as ElvUI's own code defines them. Not
-- listed in the .toc, not in releases.

---What a filter group had before.
---@class LibLeaveItOutBefore
---@field useBlocklist boolean
---@field blockList string

---ElvUI profile -> filter group -> what it had. A profile is in it while the option is on there.
---@alias LibLeaveItOutSaved table<string, table<string, LibLeaveItOutBefore>>

---@class LibLeaveItOutOptions
---@field saved fun(): LibLeaveItOutSaved a table of the addon's saved data, for all characters
---@field spells fun(spells: table<number, boolean>) sets `spells[id] = true` for each buff to leave out
---@field was? string the start of the lists the addon made before it had the library: "Tester" for "Tester 1"

---@class LibLeaveItOutList
---@field __index table
---@field options LibLeaveItOutOptions
---@field awake boolean the addon shows its buffs now
---@field leaving? string the ElvUI profile for which the option goes off
---@field IsThere fun(self: LibLeaveItOutList): boolean
---@field IsOn fun(self: LibLeaveItOutList): boolean
---@field Set fun(self: LibLeaveItOutList, on: boolean)
---@field Update fun(self: LibLeaveItOutList)
---@field Rest fun(self: LibLeaveItOutList)

---@class LibLeaveItOut
---@field lists LibLeaveItOutList[]
---@field List LibLeaveItOutList the lists' methods
---@field events? Frame
---@field late boolean something changed in combat
---@field anew? boolean an option was switched on since the last look
---@field New fun(self: LibLeaveItOut, options: LibLeaveItOutOptions): LibLeaveItOutList
---@field Refresh fun()

---@class LibLeaveItOutSpell
---@field enable boolean
---@field priority number

---@class LibLeaveItOutFilter
---@field type string
---@field spells table<number|string, LibLeaveItOutSpell>

---@class LibLeaveItOutGroup
---@field enable boolean
---@field useBlocklist boolean
---@field blockList string an aura filter's name

---@class LibLeaveItOutUnitFrames
---@field CreateAndUpdateUF fun(self: LibLeaveItOutUnitFrames, unit: string)

---@class LibLeaveItOutElvUI
---How many filter groups an aura bar has; nil on a client whose ElvUI filters another way (Era).
---@field filterMax? number
---@field GetModule fun(self: LibLeaveItOutElvUI, name: string): LibLeaveItOutUnitFrames
---@field data { GetCurrentProfile: fun(self: table): string }
---@field public private { unitframe: { enable: boolean } }
---@field db { unitframe: { units: { player: { aurabar: { friendlyFilter: { filterLists: table<string, LibLeaveItOutGroup> } } } } } }
---@field global { unitframe: { aurafilters: table<string, LibLeaveItOutFilter> } }

---ElvUI's global: its engine in [1]; nil when it is not loaded.
---@type LibLeaveItOutElvUI[]?
ElvUI = nil
