-- Hint: the next piece to slide on a solution path (solver.lua). Each hint
-- is a legal slide, following hints from any solvable position ends solved
-- in a bounded number of moves and never loops, a hint stays within the
-- reader's time budget, and it is shown, not played, and keeps the puzzle
-- out of the records and the best.
local DIR = debug.getinfo(1, "S").source:sub(2):match("(.*[/\\])") or "./"
local H = dofile(DIR .. "test_screen_harness.lua")

describe("Fifteen hint", function()
    local Solver, Board

    setup(function()
        H.setup(DIR)
        Board = require("board")
        Solver = dofile(DIR .. "solver.lua")
    end)
    teardown(function() H.teardown() end)

    -- A random solvable position: a random permutation, two pieces swapped
    -- when its parity makes it unsolvable (unlike the game's scramble, which
    -- leaves the pieces near home).
    local function randomGrid(n, seed)
        math.randomseed(seed)
        local vals = {}
        for i = 0, n * n - 1 do vals[#vals + 1] = i end
        for i = #vals, 2, -1 do
            local j = math.random(i)
            vals[i], vals[j] = vals[j], vals[i]
        end
        local grid, gap_r, flat = {}, nil, {}
        for r = 1, n do
            grid[r] = {}
            for c = 1, n do
                local v = vals[(r - 1) * n + c]
                grid[r][c] = v
                if v == 0 then gap_r = r else flat[#flat + 1] = v end
            end
        end
        local inv = 0
        for i = 1, #flat do
            for j = i + 1, #flat do if flat[i] > flat[j] then inv = inv + 1 end end
        end
        local solvable
        if n % 2 == 1 then solvable = inv % 2 == 0 else solvable = (inv + n - gap_r) % 2 == 0 end
        if not solvable then
            local a, b
            for r = 1, n do
                for c = 1, n do
                    if grid[r][c] ~= 0 then
                        if not a then a = { r, c } elseif not b then b = { r, c } end
                    end
                end
            end
            grid[a[1]][a[2]], grid[b[1]][b[2]] = grid[b[1]][b[2]], grid[a[1]][a[2]]
        end
        return grid
    end

    local function solved(grid, n)
        for r = 1, n do
            for c = 1, n do
                local want = (r == n and c == n) and 0 or (r - 1) * n + c
                if grid[r][c] ~= want then return false end
            end
        end
        return true
    end

    local function key(grid, n)
        local t = {}
        for r = 1, n do for c = 1, n do t[#t + 1] = grid[r][c] end end
        return table.concat(t, ",")
    end

    -- Follows hints to the end; returns the moves made and the slowest hint.
    local function follow(grid, n, cap)
        local moves, worst, seen = 0, 0, {}
        while true do
            local t0 = os.clock()
            local r, c = Solver.nextMove(grid, n)
            worst = math.max(worst, os.clock() - t0)
            if not r then break end
            local k = key(grid, n)
            assert.is_nil(seen[k], "a position came back")
            seen[k] = true
            local gr, gc
            for rr = 1, n do for cc = 1, n do if grid[rr][cc] == 0 then gr, gc = rr, cc end end end
            assert.are.equal(1, math.abs(gr - r) + math.abs(gc - c))
            grid[gr][gc], grid[r][c] = grid[r][c], 0
            moves = moves + 1
            assert.is_true(moves <= cap, "too many moves")
        end
        return moves, worst
    end

    for _, n in ipairs({ 3, 4, 5 }) do
        local count = n == 5 and 15 or 40
        it(n .. "x" .. n .. ": following hints from " .. count .. " random positions ends solved, no position twice", function()
            local worst = 0
            for seed = 1, count do
                local grid = randomGrid(n, seed)
                local _, w = follow(grid, n, 400)
                worst = math.max(worst, w)
                assert.is_true(solved(grid, n), "seed " .. seed)
            end
            -- ~10 ms worst on the Mac with LuaJIT's JIT off (5x5), about
            -- 0.25 s on a Kobo; busted's Lua runs in parallel with others.
            assert.is_true(worst < 0.25, "slowest hint " .. worst .. " s")
        end)
    end

    it("has nothing to hint on a solved board", function()
        local b = Board:new{ n = 4 }
        b:_buildSolved()
        assert.is_nil(Solver.nextMove(b.grid, 4))
        assert.is_nil(b:showHint(Solver))
    end)

    it("solves the game's own scrambles too", function()
        for seed = 1, 20 do
            math.randomseed(seed)
            local b = Board:new{ n = 4 }
            follow(b.grid, 4, 400)
            assert.is_true(solved(b.grid, 4))
        end
    end)

    it("is shown, not played, and cleared by the next slide", function()
        local s = H.screen("fifteen")
        local before = key(s.board.grid, s.board.n)
        s:onHint()
        assert.are.equal(before, key(s.board.grid, s.board.n))
        assert.are.equal(0, s.board.moves)
        local h = s.board.hint
        assert.is_not_nil(h)
        s:onCellTap(h.r, h.c)
        assert.are.equal(1, s.board.moves)
        assert.is_nil(s.board.hint)
    end)

    it("keeps the puzzle out of the records and the best", function()
        local s, p, store = H.screen("fifteen")
        s:onHint()
        assert.is_true(store.puzzle_current.assisted)
        -- the hint survives a save
        local s2 = H.screen("fifteen", p, store)
        assert.are.equal(1, s2.board:getHintsUsed())
        for _ = 1, 400 do
            if s.board.won then break end
            s:onHint()
            s:onCellTap(s.board.hint.r, s.board.hint.c)
        end
        assert.is_true(s.board.won)
        assert.is_nil(store.puzzle_records)
        assert.is_nil(store["best_moves_" .. s.board.n])
        -- the next puzzle, solved without help, counts
        s:onNewGame()
        local n = s.board.n
        s.board:_buildSolved()   -- one slide from solved, played by hand
        s.board.grid[n][n], s.board.grid[n][n - 1] = n * n - 1, 0
        s.board.blank_r, s.board.blank_c = n, n - 1
        s:onCellTap(n, n)
        assert.is_true(s.board.won)
        assert.are.equal(1, store.puzzle_records.solved)
        assert.are.equal(1, store["best_moves_" .. n])
    end)
end)
