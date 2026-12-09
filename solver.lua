-- ---------------------------------------------------------------------------
-- solver.lua -- the Hint's next move: one step of a solution path from any
-- solvable position, bounded for the reader (no search over whole boards).
--
-- An optimal solution is out of reach on 4×4 and 5×5 (the search behind it
-- runs into millions of positions), so the hint follows the method a person
-- uses: put the pieces back in groups, in a fixed order, never touching a
-- group once it is in place.
--   * While the part left is more than two rows tall and at least as tall
--     as it is wide, its top row: each piece alone, then the last two
--     together. Otherwise its left column, the same way.
--   * Last, the 2×2 corner: its three pieces together.
-- For the first group not yet in place, a breadth-first search over where
-- its pieces and the gap are -- every other piece is "any piece", so the
-- search sees at most 25 × 24 × 23 positions, never the whole board -- gives
-- a shortest way to put that group in place without moving the groups
-- before it. The hint is its first move.
--
-- Following hints always ends solved: the groups in place stay in place, and
-- each hint brings the group being placed one move closer (it is the first
-- move of a shortest way). Every group can be placed: the cells left free
-- around it are a block of at least two rows and two columns with more than
-- the group's pieces in it, where the pieces that do not matter can take up
-- any parity (and the last 2×2 is solvable because the whole puzzle is).
-- ---------------------------------------------------------------------------

local Solver = {}

-- The groups of home cells, in the order they are put in place.
function Solver.groups(n)
    local groups = {}
    local r0, c0 = 1, 1
    while n - r0 + 1 > 2 or n - c0 + 1 > 2 do
        local rows, cols = n - r0 + 1, n - c0 + 1
        if rows > 2 and rows >= cols then
            for c = c0, n - 2 do groups[#groups + 1] = { { r0, c } } end
            groups[#groups + 1] = { { r0, n - 1 }, { r0, n } }
            r0 = r0 + 1
        else
            for r = r0, n - 2 do groups[#groups + 1] = { { r, c0 } } end
            groups[#groups + 1] = { { n - 1, c0 }, { n, c0 } }
            c0 = c0 + 1
        end
    end
    groups[#groups + 1] = { { n - 1, n - 1 }, { n - 1, n }, { n, n - 1 } }
    return groups
end

local function homeValue(n, r, c)
    return (r - 1) * n + c
end

-- Shortest way, inside the free cells, to bring each tracked piece to its
-- home; returns the free-cell index the gap moves to first, or nil.
--   adj[i]: free neighbours of free cell i; pos[t]: free cell of piece t;
--   home[t]: its home; gap: the gap's free cell; R: number of free cells.
local function firstStep(adj, R, pos, home, gap)
    local k = #pos
    local function encode(p, g)
        local s = 0
        for t = 1, k do s = s * R + (p[t] - 1) end
        return s * R + (g - 1)
    end
    local start = encode(pos, gap)
    local first = { [start] = 0 }
    local queue, head = { start }, 1
    local p = {}
    while head <= #queue do
        local s = queue[head]
        head = head + 1
        -- decode
        local g = s % R + 1
        local rest = (s - (g - 1)) / R
        for t = k, 1, -1 do
            local v = rest % R
            p[t] = v + 1
            rest = (rest - v) / R
        end
        local done = true
        for t = 1, k do
            if p[t] ~= home[t] then done = false; break end
        end
        if done then return first[s] end
        local f = first[s]
        for _, q in ipairs(adj[g]) do
            -- The gap moves to q; the piece there (tracked or not) takes g.
            local moved
            for t = 1, k do
                if p[t] == q then moved = t; p[t] = g; break end
            end
            local ns = encode(p, q)
            if moved then p[moved] = q end
            if first[ns] == nil then
                first[ns] = (f == 0) and q or f
                queue[#queue + 1] = ns
            end
        end
    end
    return nil
end

-- The piece to slide next: r, c of the piece next to the gap, or nil when
-- the board is solved (or, never for a scrambled board, cannot be solved).
-- grid[r][c] = piece (0 = the gap), n×n.
function Solver.nextMove(grid, n)
    local groups = Solver.groups(n)
    local locked = {}
    for _, group in ipairs(groups) do
        local placed = true
        for _, cell in ipairs(group) do
            if grid[cell[1]][cell[2]] ~= homeValue(n, cell[1], cell[2]) then
                placed = false
                break
            end
        end
        if not placed then
            -- Number the free cells and link them.
            local index, cells, R = {}, {}, 0
            for r = 1, n do
                for c = 1, n do
                    if not locked[(r - 1) * n + c] then
                        R = R + 1
                        index[(r - 1) * n + c] = R
                        cells[R] = { r, c }
                    end
                end
            end
            local adj = {}
            for i = 1, R do
                local r, c = cells[i][1], cells[i][2]
                local l = {}
                for _, d in ipairs({ { -1, 0 }, { 1, 0 }, { 0, -1 }, { 0, 1 } }) do
                    local nr, nc = r + d[1], c + d[2]
                    if nr >= 1 and nr <= n and nc >= 1 and nc <= n then
                        local j = index[(nr - 1) * n + nc]
                        if j then l[#l + 1] = j end
                    end
                end
                adj[i] = l
            end
            -- Where the group's pieces and the gap are.
            local want = {}
            for t, cell in ipairs(group) do want[homeValue(n, cell[1], cell[2])] = t end
            local pos, home, gap = {}, {}, nil
            for t, cell in ipairs(group) do home[t] = index[(cell[1] - 1) * n + cell[2]] end
            for r = 1, n do
                for c = 1, n do
                    local v = grid[r][c]
                    local i = index[(r - 1) * n + c]
                    if v == 0 then
                        gap = i
                    elseif want[v] then
                        pos[want[v]] = i
                    end
                end
            end
            if not gap or #pos ~= #group then return nil end
            local q = firstStep(adj, R, pos, home, gap)
            if not q or q == 0 then return nil end
            return cells[q][1], cells[q][2]
        end
        for _, cell in ipairs(group) do locked[(cell[1] - 1) * n + cell[2]] = true end
    end
    return nil
end

return Solver
