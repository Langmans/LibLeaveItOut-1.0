-- Loaded once by busted before the spec files (see .busted), from the repository root: the test client, with a
-- stand-in for ElvUI after its own code.

---Runs the library's file, as an addon that embeds it does.
function LoadLibrary()
    assert(loadfile("LibLeaveItOut-1.0.lua"))("LibLeaveItOut-1.0", {})
end

---ElvUI with one aura filter and eight groups, of which the first is on.
---@param client table
---@return table
local function ElvUIStandIn(client)
    local profiles = {}
    for _, profile in ipairs({ "DPS", "Healing" }) do
        local groups = {}
        for index = 1, 8 do
            groups["group" .. index] = { enable = index == 1, useBlocklist = false, blockList = "Blacklist" }
        end
        profiles[profile] = {
            unitframe = { units = { player = { aurabar = { friendlyFilter = { filterLists = groups } } } } },
        }
    end
    local E = {
        filterMax = 8,
        global = { unitframe = { aurafilters = { Blacklist = { type = "Blacklist", spells = {} } } } },
        private = { unitframe = { enable = true } },
        db = profiles.DPS,
        data = {
            GetCurrentProfile = function()
                return client.profile
            end,
        },
    }
    function E:GetModule(name)
        assert(self == E and name == "UnitFrames")
        return {
            CreateAndUpdateUF = function(_, unit)
                assert(unit == "player" and not client.combat, "a protected frame in combat")
                client.drawn = client.drawn + 1
            end,
        }
    end
    function client:Switch(profile)
        self.profile, E.db = profile, profiles[profile]
    end
    return E
end

---A fresh client with the library loaded: `drawn` is how often ElvUI set the player's frame up again.
---@param opts { elvui: boolean? }?
---@return table
function NewClient(opts)
    local client = { drawn = 0, profile = "DPS", combat = false, errors = {} }
    LibStub = nil
    dofile("Libs/LibStub/LibStub.lua")
    -- As in the game: an error goes to the error handler, and the caller goes on.
    securecallfunction = function(run, ...)
        local ok, message = pcall(run, ...)
        if not ok then client.errors[#client.errors + 1] = message end
    end
    wipe = function(from)
        for key in pairs(from) do
            from[key] = nil
        end
        return from
    end
    InCombatLockdown = function()
        return client.combat
    end
    CreateFrame = function()
        client.frames = (client.frames or 0) + 1
        local frame = {}
        function frame:RegisterEvent(event)
            assert(event == "PLAYER_REGEN_ENABLED")
        end
        function frame:SetScript(script, handler)
            assert(script == "OnEvent")
            client.onEvent = handler
        end
        return frame
    end
    ElvUI = not (opts and opts.elvui == false) and { ElvUIStandIn(client) } or nil
    LoadLibrary()
    client.lib = LibStub("LibLeaveItOut-1.0")
    if ElvUI then client.filters = ElvUI[1].global.unitframe.aurafilters end
    function client:Group(index)
        return ElvUI[1].db.unitframe.units.player.aurabar.friendlyFilter.filterLists["group" .. (index or 1)]
    end
    function client:Combat(on)
        self.combat = on
        if not on then self.onEvent() end
    end
    return client
end
