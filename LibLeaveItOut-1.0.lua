-- LibLeaveItOut-1.0: keeps the buffs an addon shows itself off ElvUI's aura bars of the player.
--
-- Those bars have filter groups, each with a list of spells to block. Every group that is on gets a list of the
-- library's: what its list had, plus the buffs of every addon that asked. ElvUI's lists stay as they are, as
-- other frames use them too, and each addon keeps what a group had, to put back.

local MAJOR, MINOR = "LibLeaveItOut-1.0", 1
---@type LibLeaveItOut
local lib = LibStub:NewLibrary(MAJOR, MINOR)
if not lib then return end

local NAME = "Shown elsewhere %d" -- the library's list for a group, as the player sees it in ElvUI
local ELVUI_LIST = "Blacklist" -- the list a group has in a new ElvUI profile

-- What outlives this copy of the library when a newer one takes over.
---@type LibLeaveItOutList[]
lib.lists = lib.lists or {}
lib.late = lib.late or false
lib.List = lib.List or {}
local List = lib.List
List.__index = List

---ElvUI's engine and the filter groups of the player's aura bars; nil without them.
---@return LibLeaveItOutElvUI?
---@return table<string, LibLeaveItOutGroup>?
local function Groups()
    local E = type(ElvUI) == "table" and (ElvUI --[[@as LibLeaveItOutElvUI[] ]])[1] or nil
    if not E or not E.filterMax or not E.private.unitframe.enable then return nil end
    return E, E.db.unitframe.units.player.aurabar.friendlyFilter.filterLists
end

---What an addon kept for a profile; nil while its option is off there.
---@param list LibLeaveItOutList
---@param profile string
---@return table<string, LibLeaveItOutBefore>?
local function Kept(list, profile)
    local kept = list.options.saved()[profile] --[[@as table<string, LibLeaveItOutBefore>?]]
    return kept
end

---Whether an addon's buffs are to be left out now.
---@param list LibLeaveItOutList
---@param profile string
---@return boolean
local function Wants(list, profile)
    return list.awake and list.leaving ~= profile and Kept(list, profile) ~= nil
end

---What a group had, as any of the addons kept it.
---@param name string the group's
---@param profile string
---@return LibLeaveItOutBefore?
local function Before(name, profile)
    for _, list in ipairs(lib.lists) do
        local kept = Kept(list, profile)
        if kept and kept[name] then return kept[name] end
    end
end

---Has every addon that is on keep what a group had: any of them may be the last to go.
---@param name string the group's
---@param profile string
---@param before LibLeaveItOutBefore
local function Share(name, profile, before)
    for _, list in ipairs(lib.lists) do
        local kept = Kept(list, profile)
        if kept then kept[name] = { useBlocklist = before.useBlocklist, blockList = before.blockList } end
    end
end

---Moves a group from the list an addon made before it had the library to the library's.
---@param group LibLeaveItOutGroup
---@param index string the group's number
---@param filters table<string, LibLeaveItOutFilter>
---@return boolean changed
local function Adopt(group, index, filters)
    for _, list in ipairs(lib.lists) do
        local old = list.options.was and list.options.was .. " " .. index
        if old and group.blockList == old then
            group.blockList, filters[old] = NAME:format(index), nil
            return true
        end
    end
    return false
end

---What a group should block: what it blocked before, and the addons' buffs.
---@param before LibLeaveItOutFilter?
---@param shown table<number, boolean>
---@return table<number|string, LibLeaveItOutSpell>
local function Blocked(before, shown)
    ---@type table<number|string, LibLeaveItOutSpell>
    local spells = {}
    for id, spell in pairs(before and before.spells or {}) do
        if spell.enable then spells[id] = { enable = true, priority = 0 } end
    end
    for id in pairs(shown) do
        spells[id] = { enable = true, priority = 0 }
    end
    return spells
end

---Whether two lists block the same spells.
---@param a table<number|string, LibLeaveItOutSpell>
---@param b table<number|string, LibLeaveItOutSpell>
---@return boolean
local function Same(a, b)
    for id in pairs(a) do
        if not b[id] then return false end
    end
    for id in pairs(b) do
        if not a[id] then return false end
    end
    return true
end

---Puts the library's lists in the groups.
---@param groups table<string, LibLeaveItOutGroup>
---@param filters table<string, LibLeaveItOutFilter>
---@param profile string
---@param shown table<number, boolean>
---@return boolean changed
local function Take(groups, filters, profile, shown)
    local changed = false
    for name, group in pairs(groups) do
        local index = name:match("%d+") --[[@as string]]
        local ours = NAME:format(index)
        changed = Adopt(group, index, filters) or changed
        local before = Before(name, profile)
        -- With the option switched on anew, a list you picked since is what the group had.
        if lib.anew and group.blockList ~= ours then before = nil end
        if group.enable and not before then
            -- A profile copied from one with the library's list has that list already: then ElvUI's default.
            local copied = group.blockList == ours
            before = {
                useBlocklist = group.useBlocklist and not copied,
                blockList = copied and ELVUI_LIST or group.blockList,
            }
            group.useBlocklist, group.blockList = true, ours
            changed = true
        end
        if before then
            Share(name, profile, before)
            local spells = Blocked(before.useBlocklist and filters[before.blockList] or nil, shown)
            if not filters[ours] or not Same(filters[ours].spells, spells) then
                filters[ours] = { type = "Blacklist", spells = spells }
                changed = true
            end
        end
    end
    return changed
end

---Gives the groups back what they had, unless you picked another list since.
---@param groups table<string, LibLeaveItOutGroup>
---@param filters table<string, LibLeaveItOutFilter>
---@param profile string
---@return boolean changed
local function GiveBack(groups, filters, profile)
    local changed = false
    for name, group in pairs(groups) do
        local before = Before(name, profile)
        if before and group.blockList == NAME:format(name:match("%d+")) then
            group.useBlocklist = before.useBlocklist
            group.blockList = filters[before.blockList] and before.blockList or ELVUI_LIST
            changed = true
        end
    end
    for _, list in ipairs(lib.lists) do
        local kept = Kept(list, profile)
        if kept then wipe(kept) end
    end
    return changed
end

---Forgets the profile for the addons whose option went off, and the library's lists once no profile uses them.
---@param E LibLeaveItOutElvUI
local function Leave(E)
    local left, used = false, false
    for _, list in ipairs(lib.lists) do
        local saved = list.options.saved()
        if list.leaving then
            saved[list.leaving], list.leaving, left = nil, nil, true
        end
        used = used or next(saved) ~= nil
    end
    if not left or used then return end
    for index = 1, E.filterMax do
        E.global.unitframe.aurafilters[NAME:format(index)] = nil
    end
end

---Brings ElvUI in line with what all the addons ask. In combat its frame cannot be set up: the end does it then.
function lib.Refresh()
    local E, groups = Groups()
    lib.late = E ~= nil and InCombatLockdown()
    if not E or not groups or lib.late then return end
    local filters = E.global.unitframe.aurafilters
    local profile = E.data:GetCurrentProfile() --[[@as string]]
    local wanted = false
    ---@type table<number, boolean>
    local shown = {}
    for _, list in ipairs(lib.lists) do
        if Wants(list, profile) then
            wanted = true
            securecallfunction(list.options.spells, shown)
        end
    end
    local changed
    if wanted then
        changed = Take(groups, filters, profile, shown)
    else
        changed = GiveBack(groups, filters, profile)
    end
    lib.anew = false
    Leave(E)
    if changed then E:GetModule("UnitFrames"):CreateAndUpdateUF("player") end
end

---Whether this player has what the option is about: ElvUI's aura bars, with filter groups.
---@return boolean
function List:IsThere()
    return Groups() ~= nil
end

---Whether the option is on, for the ElvUI profile in use.
---@return boolean
function List:IsOn()
    local E = Groups()
    if not E then return false end
    local profile = E.data:GetCurrentProfile() --[[@as string]]
    return self.leaving ~= profile and Kept(self, profile) ~= nil
end

---Switches the option, for the ElvUI profile in use.
---@param on boolean
function List:Set(on)
    local E = Groups()
    if not E then return end
    local saved = self.options.saved()
    local profile = E.data:GetCurrentProfile() --[[@as string]]
    if on then
        saved[profile] = saved[profile] or {}
        self.leaving, self.awake, lib.anew = nil, true, true
    elseif saved[profile] then
        self.leaving = profile
    end
    lib.Refresh()
end

---Tells that the addon shows its buffs, or that they changed.
function List:Update()
    self.awake = true
    -- Without the option there is nothing to say, and the others may still be on their way at login.
    if self:IsOn() then lib.Refresh() end
end

---Tells that the addon shows nothing for now. The option stays on, for the next Update.
function List:Rest()
    self.awake = false
    lib.Refresh()
end

---A list of buffs for one addon. It does nothing until Update or Set.
---@param options LibLeaveItOutOptions
---@return LibLeaveItOutList
function lib:New(options)
    ---@type LibLeaveItOutList
    local list = setmetatable({ options = options, awake = false }, List)
    self.lists[#self.lists + 1] = list
    return list
end

lib.events = lib.events or CreateFrame("Frame")
lib.events:RegisterEvent("PLAYER_REGEN_ENABLED")
lib.events:SetScript("OnEvent", function()
    if lib.late then lib.Refresh() end
end)
