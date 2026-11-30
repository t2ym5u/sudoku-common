-- Spec for the cell constraints of logic_solver.lua (even/odd cells, Kropki
-- dots) and their use by puzzle_generator.createPuzzle. Self-contained.
local DIR = debug.getinfo(1, "S").source:sub(2):match("(.*[/\\])") or "./"
package.path = DIR .. "?.lua;" .. package.path

local LS = require("logic_solver")
local PG = require("puzzle_generator")

local N = 9

-- Pair relations read off two digits, per kind of grid; nil = no pair.
local RELATIONS = {
    -- Kropki: white beats black for 1-2, "none" where neither holds.
    kropki = function(a, b)
        return (math.abs(a - b) == 1) and "white" or (a == 2 * b or b == 2 * a) and "black" or "none"
    end,
    consecutive = function(a, b) return math.abs(a - b) == 1 and "white" or "nonconsec" end,
    xv = function(a, b) return a + b == 10 and "x" or a + b == 5 and "v" or "xv_none" end,
}

-- Constraints read off a solved grid: `marks` random cells get their parity
-- (allowed mask); with `kind`, every pair of side-by-side cells gets its
-- relation (RELATIONS), or, for "knight", every pair a knight's move apart
-- gets "diff".
local function consFrom(sol, marks, kind, randInt)
    local cons = { allowed = {}, pairs = {} }
    if marks and marks > 0 then
        local cells = {}
        for i = 1, N * N do cells[i] = i end
        for i = #cells, 2, -1 do
            local j = randInt(i)
            cells[i], cells[j] = cells[j], cells[i]
        end
        local even, odd = 0, 0
        for d = 1, N do
            if d % 2 == 0 then even = even + 2 ^ (d - 1) else odd = odd + 2 ^ (d - 1) end
        end
        for k = 1, marks do
            local idx = cells[k]
            local r, c = math.floor((idx - 1) / N) + 1, (idx - 1) % N + 1
            cons.allowed[idx] = sol[r][c] % 2 == 0 and even or odd
        end
    end
    if kind == "knight" then
        for r = 1, N do
            for c = 1, N do
                for _, d in ipairs({ { 1, 2 }, { 2, 1 }, { 1, -2 }, { 2, -1 } }) do
                    local r2, c2 = r + d[1], c + d[2]
                    if r2 <= N and c2 >= 1 and c2 <= N then
                        cons.pairs[#cons.pairs + 1] = { a = (r - 1) * N + c, b = (r2 - 1) * N + c2, rel = "diff" }
                    end
                end
            end
        end
    elseif kind then
        for r = 1, N do
            for c = 1, N do
                for _, d in ipairs({ { 0, 1 }, { 1, 0 } }) do
                    local r2, c2 = r + d[1], c + d[2]
                    if r2 <= N and c2 <= N then
                        local rel = RELATIONS[kind](sol[r][c], sol[r2][c2])
                        cons.pairs[#cons.pairs + 1] = { a = (r - 1) * N + c, b = (r2 - 1) * N + c2, rel = rel }
                    end
                end
            end
        end
    end
    return cons
end

-- Independent check: plain backtracking over rows, columns, boxes and the
-- constraints, counting solutions up to `limit`.
local function countWith(puzzle, cons, limit)
    local g = {}
    for r = 1, N do g[r] = {} for c = 1, N do g[r][c] = puzzle[r][c] end end
    local rel = LS.relMasks(N)
    local partner = {}
    for _, p in ipairs(cons.pairs or {}) do
        partner[p.a] = partner[p.a] or {}
        partner[p.b] = partner[p.b] or {}
        table.insert(partner[p.a], { p.b, rel[p.rel] })
        table.insert(partner[p.b], { p.a, rel[p.rel] })
    end
    local function ok(r, c, v)
        local idx = (r - 1) * N + c
        local m = 2 ^ (v - 1)
        if cons.allowed and cons.allowed[idx] and math.floor(cons.allowed[idx] / m) % 2 == 0 then return false end
        for k = 1, N do
            if g[r][k] == v or g[k][c] == v then return false end
        end
        local br, bc = math.floor((r - 1) / 3) * 3, math.floor((c - 1) / 3) * 3
        for i = 1, 3 do for j = 1, 3 do if g[br + i][bc + j] == v then return false end end end
        for _, pj in ipairs(partner[idx] or {}) do
            local j = pj[1]
            local w = g[math.floor((j - 1) / N) + 1][(j - 1) % N + 1]
            if w ~= 0 and math.floor(pj[2][v] / 2 ^ (w - 1)) % 2 == 0 then return false end
        end
        return true
    end
    local count = 0
    local function search(i)
        if count >= limit then return end
        if i > N * N then count = count + 1 return end
        local r, c = math.floor((i - 1) / N) + 1, (i - 1) % N + 1
        if g[r][c] ~= 0 then
            -- A clue must also agree with its placed partners.
            local v = g[r][c]
            g[r][c] = 0
            local fine = ok(r, c, v)
            g[r][c] = v
            if fine then search(i + 1) end
            return
        end
        for v = 1, N do
            if ok(r, c, v) then
                g[r][c] = v
                search(i + 1)
                g[r][c] = 0
                if count >= limit then return end
            end
        end
    end
    search(1)
    return count
end

local function solved(seed)
    math.randomseed(seed)
    return PG.generateSolvedBoard(N, 3, 3, nil, math.random)
end

local function givens(p)
    local k = 0
    for r = 1, N do for c = 1, N do if p[r][c] ~= 0 then k = k + 1 end end end
    return k
end

describe("logic_solver cell constraints", function()

    it("relation masks: consecutive, double, neither", function()
        local rel = LS.relMasks(9)
        local function digits(m)
            local t = {}
            for d = 1, 9 do if math.floor(m / 2 ^ (d - 1)) % 2 == 1 then t[#t + 1] = d end end
            return table.concat(t, ",")
        end
        assert.are.equal("4,6", digits(rel.white[5]))
        assert.are.equal("2,8", digits(rel.black[4]))
        assert.are.equal("2", digits(rel.black[1]))
        assert.are.equal("1,2,3,4,5,9", digits(rel.none[7]))
        assert.are.equal("", digits(rel.black[5]))
        assert.are.equal("1,2,6,7,8,9", digits(rel.nonconsec[4]))
        assert.are.equal("7", digits(rel.x[3]))
        assert.are.equal("", digits(rel.x[5]))
        assert.are.equal("1", digits(rel.v[4]))
        assert.are.equal("2,3,5,6,7,8", digits(rel.xv_none[1]))
        assert.are.equal("1,2,3,4,6,7,8,9", digits(rel.diff[5]))
    end)

    it("an even cell never takes an odd digit", function()
        local empty = {}
        for r = 1, N do empty[r] = {} for c = 1, N do empty[r][c] = 0 end end
        local cons = { allowed = { [1] = 2 + 8 + 32 + 128 } }   -- 2, 4, 6, 8
        local cands = LS.candidates(empty, N, 3, 3, nil, cons)
        assert.are.same({ 2, 4, 6, 8 }, cands[1][1])
        assert.are.equal(9, #cands[1][2])
    end)

    it("every deduction agrees with the solution (parity and dots)", function()
        for seed = 1, 6 do
            local sol = solved(seed)
            math.randomseed(seed * 7)
            local cons = consFrom(sol, 25, seed % 2 == 0 and "kropki" or nil, math.random)
            -- Strip all but a few clues: the solver goes as far as it can.
            local p = {}
            for r = 1, N do p[r] = {} for c = 1, N do
                p[r][c] = (math.random(4) == 1) and sol[r][c] or 0
            end end
            local res = LS.solve(p, N, 3, 3, nil, { cons = cons, trace = true })
            assert.is_false(res.contradiction)
            for _, step in ipairs(res.steps) do
                for _, pl in ipairs(step.placements or {}) do
                    assert.are.equal(sol[pl.r][pl.c], pl.digit, step.technique)
                end
                for _, e in ipairs(step.eliminations or {}) do
                    assert.are_not.equal(sol[e.r][e.c], e.digit, step.technique)
                end
            end
        end
    end)

    it("the kropki technique fires, at the singles' tier", function()
        local sol = solved(3)
        local cons = consFrom(sol, 0, "kropki")
        local p = {}
        for r = 1, N do p[r] = {} for c = 1, N do p[r][c] = 0 end end
        p[5][5] = sol[5][5]
        local step = LS.nextStep(p, N, 3, 3, nil, { cons = cons, max_tier = LS.TIER.SINGLES })
        assert.is_not_nil(step)
        local res = LS.solve(p, N, 3, 3, nil, { cons = cons, max_tier = LS.TIER.SINGLES })
        assert.is_true((res.counts.kropki or 0) > 0)
    end)

    it("without constraints, nothing changes", function()
        local sol = solved(2)
        local p = PG.createPuzzle(sol, "medium", N, 3, 3, nil, function(k) return 1 + (k * 7) % k end)
        local a = LS.solve(p, N, 3, 3, nil, {})
        local b = LS.solve(p, N, 3, 3, nil, { cons = nil })
        assert.are.same(a.counts, b.counts)
    end)

    it("otherSolution respects the dots", function()
        local sol = solved(5)
        local cons = consFrom(sol, 0, "kropki")
        -- Full grid minus one cell: with the dots, the cell's digit is the
        -- only one, and the search agrees.
        local p = {}
        for r = 1, N do p[r] = {} for c = 1, N do p[r][c] = sol[r][c] end end
        p[1][1] = 0
        local ctx, st = LS.digState(N, 3, 3, nil, cons)
        st = LS.stateWithClues(ctx, st, p)
        assert.is_false(LS.otherSolution(ctx, st, 1, sol[1][1], 2000))
    end)
end)

describe("createPuzzle with cell constraints", function()

    local function check(kind, levels, seeds)
        for _, d in ipairs(levels) do
            local with, without = 0, 0
            for seed = 1, seeds do
                local sol = solved(seed)
                if kind == "knight" then
                    -- The rule binds the solution too: fill it with the rule.
                    math.randomseed(seed)
                    sol = PG.fillWithDiffPairs(N, 3, 3, consFrom(sol, 0, "knight").pairs, math.random)
                end
                math.randomseed(seed * 13)
                local cons = kind == "parity" and consFrom(sol, 30, nil, math.random)
                                              or consFrom(sol, 0, kind)
                math.randomseed(seed)
                local p = PG.createPuzzle(sol, d, N, 3, 3, nil, math.random, nil, cons)
                -- Deducible with the constraints, within the level's tier.
                local res = LS.solve(p, N, 3, 3, nil, { cons = cons, max_tier = LS.DIFFICULTY_TIER[d] })
                assert.is_true(res.solved, kind .. " " .. d .. " seed " .. seed)
                -- One solution, by the independent counter.
                assert.are.equal(1, countWith(p, cons, 2), kind .. " " .. d .. " seed " .. seed)
                with = with + givens(p)
                math.randomseed(seed)
                without = without + givens(PG.createPuzzle(sol, d, N, 3, 3, nil, math.random))
            end
            -- The constraints carry information: fewer clues are left.
            assert.is_true(with < without, ("%s %s: %d >= %d"):format(kind, d, with, without))
        end
    end

    it("even/odd cells: deducible, unique, fewer clues", function()
        check("parity", { "easy", "hard" }, 3)
    end)

    it("Kropki dots: deducible, unique, fewer clues", function()
        check("kropki", { "easy", "hard" }, 3)
    end)

    it("Consecutive (every white dot shown): deducible, unique, fewer clues", function()
        check("consecutive", { "easy", "hard" }, 3)
    end)

    it("XV (every mark shown): deducible, unique, fewer clues", function()
        check("xv", { "easy", "hard" }, 3)
    end)

    it("anti-knight: deducible, unique, fewer clues", function()
        check("knight", { "easy", "hard" }, 3)
    end)
end)
