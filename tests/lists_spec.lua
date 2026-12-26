-- The buffs of one or more addons, kept off ElvUI's aura bars.

describe("LibLeaveItOut", function()
    local OURS = "Shown elsewhere 1"
    local client

    ---An addon that uses the library, with the buffs it shows.
    local function addon(ids, options)
        local self = { saved = {}, ids = ids }
        self.list = client.lib:New({
            saved = function()
                return self.saved
            end,
            spells = function(spells)
                for _, id in ipairs(self.ids) do
                    spells[id] = true
                end
            end,
            was = options and options.was,
        })
        return self
    end
    ---The spells a filter blocks, in order.
    local function blocked(name)
        local ids = {}
        for id, spell in pairs(client.filters[name or OURS].spells) do
            assert.is_true(spell.enable)
            ids[#ids + 1] = id
        end
        table.sort(ids)
        return ids
    end

    before_each(function()
        client = NewClient()
    end)
    after_each(function()
        assert.are.same({}, client.errors)
    end)

    it("leaves an addon's buffs out, on top of what was left out, and gives the group its own list back", function()
        client:Group().useBlocklist = true
        client.filters.Blacklist.spells = {
            [111] = { enable = true, priority = 0 },
            [222] = { enable = false, priority = 0 },
        }
        local bar = addon({ 17, 543 })
        bar.list:Update()
        assert.are.equal(0, client.drawn, "off at first")
        assert.is_true(bar.list:IsThere())
        assert.is_false(bar.list:IsOn())
        bar.list:Set(true)
        assert.is_true(bar.list:IsOn())
        assert.are.equal(OURS, client:Group().blockList)
        assert.are.same({ 17, 111, 543 }, blocked())
        assert.are.equal("Blacklist", client:Group(2).blockList, "a group that is off")
        assert.is_nil(client.filters.Blacklist.spells[17])
        assert.are.equal(1, client.drawn)
        bar.list:Update()
        assert.are.equal(1, client.drawn, "nothing new")
        bar.ids = { 17 }
        bar.list:Update()
        assert.are.same({ 17, 111 }, blocked())
        assert.are.equal(2, client.drawn)
        bar.list:Set(false)
        assert.is_false(bar.list:IsOn())
        assert.are.equal("Blacklist", client:Group().blockList)
        assert.is_true(client:Group().useBlocklist)
        assert.is_nil(client.filters[OURS])
        assert.are.equal(3, client.drawn)
    end)

    it("does not block what a list says that the group did not use", function()
        client.filters.Blacklist.spells[111] = { enable = true, priority = 0 }
        local bar = addon({ 17 })
        bar.list:Set(true)
        assert.are.same({ 17 }, blocked())
        bar.list:Set(false)
        assert.is_false(client:Group().useBlocklist)
    end)

    it("shares one list between addons, whichever goes first", function()
        for first = 1, 2 do
            client = NewClient()
            client:Group().useBlocklist, client:Group().blockList = true, "Mine"
            client.filters.Mine = { type = "Blacklist", spells = { [111] = { enable = true, priority = 0 } } }
            local both = { addon({ 17 }), addon({ 20375 }) }
            both[1].list:Set(true)
            both[2].list:Set(true)
            assert.are.same({ 17, 111, 20375 }, blocked())
            both[first].list:Set(false)
            assert.are.same(first == 1 and { 111, 20375 } or { 17, 111 }, blocked())
            assert.are.equal(OURS, client:Group().blockList)
            both[3 - first].list:Set(false)
            assert.are.equal("Mine", client:Group().blockList)
            assert.is_nil(client.filters[OURS])
        end
    end)

    it("shows them again while an addon rests, and leaves them out after", function()
        local bar, tracker = addon({ 17 }), addon({ 20375 })
        bar.list:Set(true)
        tracker.list:Set(true)
        tracker.list:Rest()
        assert.is_true(tracker.list:IsOn())
        assert.are.same({ 17 }, blocked())
        bar.list:Rest()
        assert.are.equal("Blacklist", client:Group().blockList)
        assert.is_table(client.filters[OURS])
        tracker.list:Update()
        assert.are.equal(OURS, client:Group().blockList)
        assert.are.same({ 20375 }, blocked())
    end)

    it("is still on after a login", function()
        local bar = addon({ 17 })
        bar.list:Set(true)
        local filters, group, saved = client.filters, client:Group(), bar.saved
        client = NewClient()
        ElvUI[1].global.unitframe.aurafilters, client.filters = filters, filters
        ElvUI[1].db.unitframe.units.player.aurabar.friendlyFilter.filterLists.group1 = group
        bar = addon({ 17 })
        bar.saved = saved
        bar.list:Update()
        assert.are.equal(0, client.drawn, "nothing new")
        bar.list:Set(false)
        assert.are.equal("Blacklist", group.blockList)
    end)

    it("leaves what another addon left out alone while the option is off", function()
        local tracker, bar = addon({ 20375 }), addon({ 17 })
        tracker.saved.DPS = { group1 = { useBlocklist = false, blockList = "Blacklist" } }
        client:Group().useBlocklist, client:Group().blockList = true, OURS
        bar.list:Update()
        assert.are.equal(OURS, client:Group().blockList, "the tracker is still to come")
        assert.are.equal(0, client.drawn)
    end)

    it("keeps the list you picked yourself since", function()
        local bar = addon({ 17 })
        bar.list:Set(true)
        client:Group().blockList = "Mine"
        bar.list:Update()
        assert.are.equal("Mine", client:Group().blockList)
        bar.list:Set(false)
        assert.are.equal("Mine", client:Group().blockList)
        assert.is_true(client:Group().useBlocklist)
    end)

    it("falls back on ElvUI's own list when the old one is gone, or was the library's", function()
        client:Group().useBlocklist, client:Group().blockList = true, "Gone"
        local bar = addon({ 17 })
        bar.list:Set(true)
        bar.list:Set(false)
        assert.are.equal("Blacklist", client:Group().blockList)
        -- As in a profile copied from one with the library's list.
        client:Group().useBlocklist, client:Group().blockList = true, OURS
        client.filters[OURS] = { type = "Blacklist", spells = { [999] = { enable = true, priority = 0 } } }
        bar.list:Set(true)
        assert.are.same({ 17 }, blocked())
        bar.list:Set(false)
        assert.are.equal("Blacklist", client:Group().blockList)
        assert.is_false(client:Group().useBlocklist)
    end)

    it("takes over a list the addon made before", function()
        local bar = addon({ 17 }, { was = "Tester" })
        bar.saved.DPS = { group1 = { useBlocklist = false, blockList = "Blacklist" } }
        client:Group().useBlocklist, client:Group().blockList = true, "Tester 1"
        client.filters["Tester 1"] = { type = "Blacklist", spells = { [5] = { enable = true, priority = 0 } } }
        bar.list:Update()
        assert.are.equal(OURS, client:Group().blockList)
        assert.are.same({ 17 }, blocked())
        assert.is_nil(client.filters["Tester 1"])
        bar.list:Set(false)
        assert.are.equal("Blacklist", client:Group().blockList)
        assert.is_false(client:Group().useBlocklist)
    end)

    it("is set per ElvUI profile", function()
        local bar = addon({ 17 })
        bar.list:Set(true)
        client:Switch("Healing")
        assert.is_false(bar.list:IsOn())
        bar.list:Set(true)
        assert.are.equal(OURS, client:Group().blockList)
        bar.list:Set(false)
        assert.is_table(client.filters[OURS], "the other profile still uses it")
        client:Switch("DPS")
        bar.list:Set(false)
        assert.is_nil(client.filters[OURS])
    end)

    it("waits for the end of combat", function()
        local bar = addon({ 17 })
        client:Combat(true)
        bar.list:Set(true)
        assert.is_true(bar.list:IsOn())
        assert.are.equal("Blacklist", client:Group().blockList)
        client:Combat(false)
        assert.are.equal(OURS, client:Group().blockList)
        client:Combat(true)
        bar.list:Set(false)
        assert.is_false(bar.list:IsOn())
        client:Combat(false)
        assert.are.equal("Blacklist", client:Group().blockList)
        assert.are.equal(2, client.drawn)
        client:Combat(true)
        client:Combat(false)
        assert.are.equal(2, client.drawn)
    end)

    it("does nothing without ElvUI, its unit frames or its filter groups", function()
        for _, without in ipairs({ "elvui", "unitframe", "groups" }) do
            client = NewClient({ elvui = without ~= "elvui" })
            if without == "unitframe" then ElvUI[1].private.unitframe.enable = false end
            if without == "groups" then ElvUI[1].filterMax = nil end
            local bar = addon({ 17 })
            assert.is_false(bar.list:IsThere())
            bar.list:Set(true)
            bar.list:Update()
            assert.is_false(bar.list:IsOn())
            assert.are.same({}, bar.saved)
            assert.are.equal(0, client.drawn)
        end
    end)

    it("goes on when one addon's spells fail", function()
        local bar, broken = addon({ 17 }), addon({ 1 })
        broken.list:Set(true)
        broken.ids = nil
        bar.list:Set(true)
        assert.are.same({ 17 }, blocked())
        assert.are.equal(1, #client.errors)
        client.errors = {}
    end)

    it("hands its lists to a newer copy of itself", function()
        local bar = addon({ 17 })
        bar.list:Set(true)
        LibStub.minors["LibLeaveItOut-1.0"] = 0
        LoadLibrary()
        local tracker = addon({ 20375 })
        tracker.list:Set(true)
        assert.are.same({ 17, 20375 }, blocked())
        assert.are.equal(1, client.frames)
        LoadLibrary()
        assert.are.equal(client.lib, LibStub("LibLeaveItOut-1.0"))
    end)
end)
