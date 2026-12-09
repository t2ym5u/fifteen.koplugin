-- The picture of the board is a full-board blitbuffer. The widget used to
-- keep one per picture × size, never freed (tens of MB on a 256 MB reader
-- after rotations, size changes and new games). It now keeps one, frees the
-- one it replaces, and the screen frees it on close.
local DIR = debug.getinfo(1, "S").source:sub(2):match("(.*[/\\])") or "./"

describe("board image cache", function()
    local saved = {}
    local rendered, freed

    local function stub()
        return setmetatable({}, {
            __index = function(t, k) local s = stub(); rawset(t, k, s); return s end,
            __call  = function(_, a, b) if b ~= nil then return b end return a end,
        })
    end
    local function stubSearcher(name) return function() return stub() end, name end

    local Widget, Screen

    setup(function()
        saved.path = package.path
        package.path = DIR .. "common/?.lua;" .. package.path
        saved.loaded = {}
        for k, v in pairs(package.loaded) do saved.loaded[k] = v end
        for k in pairs(saved.loaded) do
            if type(k) == "string" and k:sub(1, #DIR) == DIR then package.loaded[k] = nil end
        end
        for _, name in ipairs({ "screen_base", "i18n", "grid_widget_base", "menu_helper" }) do
            package.loaded[name] = stub()
        end
        package.loaded["ui/renderimage"] = {
            renderImageFile = function(_, file, _, w, h)
                local bb = { file = file, w = w, h = h }
                function bb.free(b) freed[#freed + 1] = b end
                rendered[#rendered + 1] = bb
                return bb
            end,
        }
        local searchers = package.searchers or package.loaders
        searchers[#searchers + 1] = stubSearcher
        Screen = dofile(DIR .. "screen.lua")
        Widget = package.loaded[DIR .. "board_widget"]
    end)

    teardown(function()
        local searchers = package.searchers or package.loaders
        for i = #searchers, 1, -1 do
            if searchers[i] == stubSearcher then table.remove(searchers, i) end
        end
        for k in pairs(package.loaded) do
            if saved.loaded[k] == nil then package.loaded[k] = nil end
        end
        for k, v in pairs(saved.loaded) do package.loaded[k] = v end
        package.path = saved.path
    end)

    before_each(function()
        Widget.releaseImage()
        rendered, freed = {}, {}
    end)

    it("renders a picture once per size", function()
        local a = Widget.getBoardImage("cat", 400, 400)
        assert.are.equal(a, Widget.getBoardImage("cat", 400, 400))
        assert.are.equal(1, #rendered)
        assert.are.equal(0, #freed)
    end)

    it("keeps one image and frees the one it replaces", function()
        local a = Widget.getBoardImage("cat", 400, 400)
        local b = Widget.getBoardImage("cat", 300, 300)
        assert.are.same({ a }, freed)
        local c = Widget.getBoardImage("dog", 300, 300)
        assert.are.same({ a, b }, freed)
        -- Back to an earlier key: rendered again, not kept from before.
        Widget.getBoardImage("cat", 400, 400)
        assert.are.equal(4, #rendered)
        assert.are.same({ a, b, c }, freed)
    end)

    it("frees the image when the screen closes", function()
        local a = Widget.getBoardImage("cat", 400, 400)
        local scr = setmetatable({ board_widget = { image_bb = a } }, { __index = Screen })
        scr:onCloseWidget()
        assert.are.same({ a }, freed)
        assert.is_nil(scr.board_widget.image_bb)
        -- Reopening renders it again.
        Widget.getBoardImage("cat", 400, 400)
        assert.are.equal(2, #rendered)
    end)
end)
