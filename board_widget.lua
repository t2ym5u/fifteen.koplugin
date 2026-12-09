local Blitbuffer     = require("ffi/blitbuffer")
local Device         = require("device")
local Font           = require("ui/font")
local Geom           = require("ui/geometry")
local GestureRange   = require("ui/gesturerange")
local InputContainer = require("ui/widget/container/inputcontainer")
local RenderText     = require("ui/rendertext")
local Size           = require("ui/size")
local UIManager      = require("ui/uimanager")

local gwb      = require("grid_widget_base")
local drawLine = gwb.drawLine

local C_BG      = Blitbuffer.COLOR_WHITE
local C_TILE    = Blitbuffer.COLOR_GRAY_E
local C_EMPTY   = Blitbuffer.COLOR_WHITE
local C_BORDER  = Blitbuffer.COLOR_BLACK
local C_GRID    = Blitbuffer.COLOR_GRAY_9
local C_TEXT    = Blitbuffer.COLOR_BLACK

-- ---------------------------------------------------------------------------
-- Picture image loading (sliced into n×n pieces at paint time)
-- ---------------------------------------------------------------------------

local _img_dir   = (debug.getinfo(1, "S").source:sub(2):match("(.*[/\\])") or "./") .. "images/"
-- One entry only: a full-board image is a few hundred KB, and a new size or
-- picture (rotation, grid size, new game) makes the previous one useless.
-- The replaced blitbuffer is freed at once; the screen frees the last one
-- when it closes (FifteenBoardWidget.releaseImage).
local _img_key = nil   -- "name:w:h" of the entry
local _img_bb  = nil   -- its blitbuffer, or false (load failed)

local function releaseImage()
    if _img_bb then _img_bb:free() end
    _img_key, _img_bb = nil, nil
end

-- Loads and scales the named image to exactly (w, h) pixels so each of its
-- n×n pieces lines up perfectly with a board cell — no per-tile scaling
-- needed at blit time.
local function getBoardImage(name, w, h)
    if not name then return nil end
    local key = name .. ":" .. w .. ":" .. h
    if key == _img_key then return _img_bb or nil end
    releaseImage()
    local ok, RenderImage = pcall(require, "ui/renderimage")
    local img = ok and RenderImage:renderImageFile(_img_dir .. name .. ".png", false, w, h) or nil
    _img_key, _img_bb = key, img or false
    return img
end

-- ---------------------------------------------------------------------------
-- FifteenBoardWidget
-- ---------------------------------------------------------------------------

local FifteenBoardWidget = InputContainer:extend{
    board       = nil,
    cellTapCallback = nil,
    max_width   = 0,
    max_height  = 0,
}

function FifteenBoardWidget:init()
    local board = self.board
    local n     = board.n

    local cell = math.floor(math.min(self.max_width / n, self.max_height / n))
    cell = math.max(cell, 16)
    self.cell = cell
    self.w    = cell * n
    self.h    = cell * n
    self.dimen = Geom:new{ w = self.w, h = self.h }

    -- Largest face whose ink for the widest label ("15", "24", ...) fits
    -- the tile. Measured unbounded (with a width limit sizeUtf8Text
    -- truncates, so a width test against it can never fail); ink height is
    -- y_top + y_bottom, both distances from the baseline. Measuring keeps it
    -- DPI-independent, unlike scaling a size off `cell`, which
    -- Font:getFace() would then scale again by DPI.
    local sample = string.rep("8", #tostring(n * n - 1))
    local lo, hi, best = 8, math.max(8, cell), 8
    while lo <= hi do
        local mid = math.floor((lo + hi) / 2)
        local m   = RenderText:sizeUtf8Text(0, Device.screen:getWidth(), Font:getFace("cfont", mid), sample, true, false)
        if m.x <= cell * 0.7 and (m.y_top + m.y_bottom) <= cell * 0.5 then
            best, lo = mid, mid + 1
        else
            hi = mid - 1
        end
    end
    self.face = Font:getFace("cfont", best)

    self.image_bb = getBoardImage(board.image, self.w, self.h)

    self.paint_rect = nil

    self.ges_events = {
        CellTap = { GestureRange:new{ ges = "tap", range = function() return self.paint_rect end } },
    }
end

-- Frees the cached board image (the screen calls it on close). A widget
-- that still holds it must not paint any more.
FifteenBoardWidget.releaseImage  = releaseImage
FifteenBoardWidget.getBoardImage = getBoardImage  -- for the specs

function FifteenBoardWidget:onCellTap(_, ges)
    if not self.paint_rect then return end
    local lx = ges.pos.x - self.paint_rect.x
    local ly = ges.pos.y - self.paint_rect.y
    if lx < 0 or ly < 0 or lx >= self.w or ly >= self.h then return end
    local c = math.floor(lx / self.cell) + 1
    local r = math.floor(ly / self.cell) + 1
    local n = self.board.n
    if r >= 1 and r <= n and c >= 1 and c <= n then
        if self.cellTapCallback then self.cellTapCallback(r, c) end
    end
    return true
end

function FifteenBoardWidget:refresh()
    UIManager:setDirty(self, function()
        return "ui", self.paint_rect or self.dimen
    end)
end

function FifteenBoardWidget:paintTo(bb, x, y)
    self.paint_rect = Geom:new{ x = x, y = y, w = self.w, h = self.h }
    local board = self.board
    local n     = board.n
    local cell  = self.cell

    bb:paintRect(x, y, self.w, self.h, C_BG)

    -- Tiles
    local pad  = math.max(2, math.floor(cell * 0.06))
    for r = 1, n do
        for c = 1, n do
            local v  = board.grid[r][c]
            local cx = x + (c - 1) * cell
            local cy = y + (r - 1) * cell
            if v == 0 then
                bb:paintRect(cx, cy, cell, cell, C_EMPTY)
            elseif self.image_bb then
                -- Piece v belongs at solved slot v, i.e. position
                -- ((v-1) // n, (v-1) % n) in the source image.
                local src_x = ((v - 1) % n) * cell
                local src_y = math.floor((v - 1) / n) * cell
                bb:blitFrom(self.image_bb, cx, cy, src_x, src_y, cell, cell)
            else
                bb:paintRect(cx + pad, cy + pad, cell - 2*pad, cell - 2*pad, C_TILE)
                local text = tostring(v)
                local m = RenderText:sizeUtf8Text(0, cell, self.face, text, true, false)
                local tx = cx + math.floor((cell - m.x) / 2)
                local ty = cy + math.floor((cell + m.y_top - m.y_bottom) / 2)
                RenderText:renderUtf8Text(bb, tx, ty, self.face, text, true, false, C_TEXT)
            end
        end
    end

    -- Grid lines
    local thin = Size.line.thin or 1
    for i = 0, n do
        drawLine(bb, x + i * cell, y,          thin, self.h, C_GRID)
        drawLine(bb, x,            y + i*cell, self.w, thin, C_GRID)
    end

    -- Hint: the piece to slide next, framed in black with a white line
    -- inside so the frame reads on a dark part of a picture too.
    local hint = board.hint
    if hint then
        local hx = x + (hint.c - 1) * cell
        local hy = y + (hint.r - 1) * cell
        local t  = math.max(4, math.floor(cell * 0.08))
        local w2 = math.max(2, math.floor(t / 2))
        bb:paintRect(hx, hy, cell, t, C_BORDER)
        bb:paintRect(hx, hy + cell - t, cell, t, C_BORDER)
        bb:paintRect(hx, hy, t, cell, C_BORDER)
        bb:paintRect(hx + cell - t, hy, t, cell, C_BORDER)
        bb:paintRect(hx + t, hy + t, cell - 2 * t, w2, C_BG)
        bb:paintRect(hx + t, hy + cell - t - w2, cell - 2 * t, w2, C_BG)
        bb:paintRect(hx + t, hy + t, w2, cell - 2 * t, C_BG)
        bb:paintRect(hx + cell - t - w2, hy + t, w2, cell - 2 * t, C_BG)
    end

    -- Border
    local thick = math.max(2, math.floor(cell * 0.06))
    drawLine(bb, x,              y,              self.w, thick, C_BORDER)
    drawLine(bb, x,              y + self.h - thick, self.w, thick, C_BORDER)
    drawLine(bb, x,              y,              thick, self.h, C_BORDER)
    drawLine(bb, x + self.w - thick, y,          thick, self.h, C_BORDER)
end

return FifteenBoardWidget
