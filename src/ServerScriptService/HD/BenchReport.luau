--!nonstrict
-- Studio only: start a benchmark job, wait for it, and summarise the rows.
local R = {}
function R.rows()
	local rows = {}
	for _, v in ipairs(game.ServerStorage.HD_Results:GetChildren()) do for l in v.Value:gmatch("[^\n]+") do table.insert(rows, l:split(",")) end end
	return rows
end
function R.pct(t, q) if #t == 0 then return 0 end table.sort(t); return t[math.clamp(math.ceil(#t * q), 1, #t)] end
function R.col(rows, i) local t = {}; for _, r in ipairs(rows) do table.insert(t, tonumber(r[i]) or 0) end; return t end
function R.run(job, wait)
	job.t = os.clock()
	workspace:SetAttribute("HD_Status", "queued")
	workspace:SetAttribute("HD_Job", game:GetService("HttpService"):JSONEncode(job))
	local t = os.clock()
	repeat task.wait(0.5) until tostring(workspace:GetAttribute("HD_Status")):find("^F") or os.clock() - t > (wait or 200)
	local s = tostring(workspace:GetAttribute("HD_Status"))
	assert(s:find("^FINISHED"), s)
	return R.rows(), s
end
function R.text(rows, hits)
	local o = {}
	for _, c in ipairs({{"dist", 4}, {"time", 5}, {"air", 6}, {"up%", 8}, {"maxv", 9}, {"pops", 10}}) do
		local t = R.col(rows, c[2])
		table.insert(o, ("%s %g/%g/%g/%g"):format(c[1], R.pct(t, 0.1), R.pct(t, 0.5), R.pct(t, 0.9), R.pct(t, 1)))
	end
	local sd, stt, ex, stuck = 0, 0, 0, 0
	local c, l = {}, {}
	for _, r in ipairs(rows) do
		sd += tonumber(r[4]) or 0; stt += tonumber(r[5]) or 0; ex += tonumber(r[11]) or 0
		if (tonumber(r[4]) or 0) < 150 then stuck += 1 end
		c[r[3]] = (c[r[3]] or 0) + 1
	end
	for k, v in pairs(c) do table.insert(l, k .. " " .. v) end
	table.sort(l)
	table.insert(o, ("avg speed %.0f, exploded %d, under 150 studs %d"):format(sd / stt, ex, stuck))
	table.insert(o, table.concat(l, ", "))
	local h, hl = {}, {}
	for _, r in ipairs(rows) do local q = (tonumber(r[4]) or 0) // 400 * 400; h[q] = (h[q] or 0) + 1 end
	for q = 0, 3600, 400 do table.insert(hl, q .. ":" .. (h[q] or 0)) end
	table.insert(o, table.concat(hl, " "))
	if hits then
		local hs, list = {}, {}
		for _, r in ipairs(rows) do for x in (r[18] or ""):gmatch("[^;]+") do
			local a = x:split(":"); local k = (tonumber(a[1]) // 40 * 40) .. a[2]
			if not hs[k] then hs[k] = {0, 0, 0}; table.insert(list, k) end
			hs[k][1] += 1; hs[k][2] += tonumber(a[3]); hs[k][3] += tonumber(a[4])
		end end
		table.sort(list, function(a, b) return hs[a][1] > hs[b][1] end)
		for i = 1, math.min(hits, #list) do local k = list[i]; list[i] = ("%s n%d j%.0f u%.0f"):format(k, hs[k][1], hs[k][2] / hs[k][1], hs[k][3] / hs[k][1]) end
		table.insert(o, table.concat(list, "; ", 1, math.min(hits, #list)))
	end
	return table.concat(o, "\n")
end
-- how much of the distance is the animal and how much is luck: n animals, reps runs each
function R.share(job)
	job.n = job.n or 24; job.reps = job.reps or 5; job.jitter = 2
	local rows = R.run(job, 290)
	local g = {}
	for _, r in ipairs(rows) do g[r[1]] = g[r[1]] or {}; table.insert(g[r[1]], tonumber(r[4])) end
	local within, means, all, k = 0, {}, 0, 0
	for _, t in pairs(g) do local a = 0; for _, v in ipairs(t) do a += v end; a /= #t; for _, v in ipairs(t) do within += (v - a) ^ 2 end; table.insert(means, a); all += a; k += #t - 1 end
	all /= #means; within /= k
	local b = 0; for _, a in ipairs(means) do b += (a - all) ^ 2 end; b = math.max(0, b / (#means - 1) - within / job.reps)
	return ("design explains %.0f%% (mean %.0f, luck sd %.0f, animal sd %.0f)"):format(100 * b / (b + within), all, within ^ 0.5, b ^ 0.5)
end
-- mean paired difference divided by its standard error; beyond about 2.5 it is unlikely to be luck.
-- Runs of one animal are alike, so each animal counts once.
function R.paired(pairsOf, i)
	local by = {}
	for k, x in pairs(pairsOf) do if x.lo and x.hi then local b = k:match("^[^/]+"); by[b] = by[b] or {}; table.insert(by[b], x.hi[i] - x.lo[i]) end end
	local d = {}
	for _, l in pairs(by) do local a = 0; for _, v in ipairs(l) do a += v end; table.insert(d, a / #l) end
	local m, v = 0, 0
	for _, x in ipairs(d) do m += x end; m /= #d
	for _, x in ipairs(d) do v += (x - m) ^ 2 end
	return m / math.max(1e-6, (v / (#d - 1) / #d) ^ 0.5)
end
-- hits for every 1,000 studs ridden, by third of the hill
function R.rate(rows, length, start)
	local z, h, w = {0, 0, 0}, {0, 0, 0}, length / 3
	for _, r in ipairs(rows) do
		local d = tonumber(r[4])
		for i = 1, 3 do z[i] += math.max(0, math.min(d, w * i) - math.max(start or 0, w * (i - 1))) end
		for x in (r[18] or ""):gmatch("[^;]+") do local s = tonumber(x:match("^%-?[%d%.]+")); if s then h[math.clamp(s // w + 1, 1, 3)] += 1 end end
	end
	local o = {}; for i = 1, 3 do o[i] = z[i] > 0 and ("%.2f (%d hits)"):format(h[i] / z[i] * 1000, h[i]) or "-" end
	return table.concat(o, ", ")
end
-- average change in distance against base, same animals and luck; each animal counts once
function R.versus(base, rows)
	local a, d = {}, {}
	for _, r in ipairs(base) do a[r[1] .. "/" .. r[2]] = tonumber(r[4]) end
	local by, mb, n = {}, 0, 0
	for _, r in ipairs(rows) do local b = a[r[1] .. "/" .. r[2]]; if b then by[r[1]] = by[r[1]] or {}; table.insert(by[r[1]], tonumber(r[4]) - b); mb += b; n += 1 end end
	for _, l in pairs(by) do local s = 0; for _, v in ipairs(l) do s += v end; table.insert(d, s / #l) end
	local m, v = 0, 0; for _, x in ipairs(d) do m += x end; m /= #d; for _, x in ipairs(d) do v += (x - m) ^ 2 end
	local se = (v / (#d - 1) / #d) ^ 0.5
	return ("%+.0f studs, give or take %.0f (%+.0f%% of %.0f)"):format(m, 2 * se, 100 * m / (mb / n), mb / n)
end
-- animals that fit a gate against animals that don't, same luck: n of each, reps rides
function R.fit(job, kinds, n)
	local Stats, C = require(game.ReplicatedStorage.HD.Stats), require(game.ReplicatedStorage.HD.Config)
	local rng, designs, tag = Random.new(job.seed or 5), {}, {}
	local fits = {fence = function(S) return S.horn == true end, log = function(S) return S.legLen >= C.Ride.legStep end, bramble = function(S) return S.ball or S.back == "shell" end}
	for _, kind in ipairs(kinds) do
		local got = {yes = 0, no = 0}
		for _ = 1, 4000 do
			local d = Stats.random(rng); local S = Stats.fromDesign(d)
			local k = fits[kind](S) and "yes" or "no"
			-- (otherwise unremarkable: it fits none of the other gates and has no wings)
			local other = S.wing > 0; for q, f in pairs(fits) do if q ~= kind and f(S) then other = true end end
			if not other and got[k] < n then got[k] += 1; table.insert(designs, d); tag[#designs] = {kind, k, got[k]} end
			if got.yes >= n and got.no >= n then break end
		end
		task.wait()
	end
	job.designs = designs; job.reps = job.reps or 10; job.jitter = 2; job.paired = true
	local rows, by = R.run(job, 800), {}
	for _, r in ipairs(rows) do local t = tag[tonumber(r[1])]; local a = by[t[1]] or {yes = {}, no = {}, pair = {}}; by[t[1]] = a
		table.insert(a[t[2]], tonumber(r[4])); local k = t[3] .. "/" .. r[2]; a.pair[k] = a.pair[k] or {}; a.pair[k][t[2]] = tonumber(r[4]) end
	local out = {}
	for _, kind in ipairs(kinds) do local a, w, c = by[kind], 0, 0
		for _, x in pairs(a.pair) do if x.yes and x.no then c += 1; if x.yes > x.no then w += 1 elseif x.yes == x.no then w += 0.5 end end end
		local y, m = R.pct(a.yes, 0.5), R.pct(a.no, 0.5)
		table.insert(out, ("%s: fits %d, does not %d (%+.0f%%), wins %.0f%% of %d pairs"):format(kind, y, m, 100 * (y / m - 1), 100 * w / c, c)) end
	return table.concat(out, "\n")
end
-- swap one part at a time on the same animals with the same luck; smallest against largest
function R.swap(job, bases, slots)
	local Stats = require(game.ReplicatedStorage.HD.Stats)
	local P, rng = Stats.pool(), Random.new(job.seed or 9)
	local base = {}
	for i = 1, bases do base[i] = Stats.random(rng, 0) end
	local val = {body = function(S) return S.mass end, head = function(S) return S.nose end, legs = function(S) return S.legLen end, tail = function(S) return S.tailLen end}
	local out = {}
	local designs, tag = {}, {}
	for _, slot in ipairs(slots) do
		for i, b in ipairs(base) do
			local lo, hi
			if val[slot] then
				local list = {}
				for _, id in ipairs(P[slot]) do local d = table.clone(b); d[slot] = id; table.insert(list, {id, val[slot](Stats.fromDesign(d))}) end
				table.sort(list, function(x, y) return x[2] < y[2] end)
				lo, hi = list[4][1], list[#list - 3][1] -- (near the ends, not the freaks)
			elseif slot == "headAcc" then local h = {}; for _, id in ipairs(P.headAcc) do local d = table.clone(b); d.headAcc = id; if Stats.fromDesign(d).horn then table.insert(h, id) end end; hi = h[rng:NextInteger(1, #h)]
			else
				local kind = slot == "shell" and "shell" or "wings"
				local h = {}; for _, id in ipairs(P.backAcc) do local d = table.clone(b); d.backAcc = id; if Stats.fromDesign(d).back == kind then table.insert(h, id) end end; hi = h[rng:NextInteger(1, #h)]
			end
			local key = (slot == "shell" or slot == "wings") and "backAcc" or slot
			for side, id in pairs({lo = lo or false, hi = hi}) do local d = table.clone(b); d[key] = id or nil; table.insert(designs, d); tag[#designs] = {slot, side, i} end
			task.wait()
		end
	end
	job.designs = designs; job.reps = job.reps or 6; job.jitter = 2; job.paired = true
	local rows = R.run(job, 800)
	local acc = {}
	for _, r in ipairs(rows) do
		local t = tag[tonumber(r[1])]; local k = t[1]
		acc[k] = acc[k] or {lo = {0, 0, 0, 0}, hi = {0, 0, 0, 0}}
		local a = acc[k][t[2]]
		acc[k].pair = acc[k].pair or {}
		local pk = t[3] .. "/" .. r[2]; acc[k].pair[pk] = acc[k].pair[pk] or {}; acc[k].pair[pk][t[2]] = {tonumber(r[4]), tonumber(r[6]), tonumber(r[7])}
		a[1] += tonumber(r[4]); a[2] += tonumber(r[6]); a[3] += tonumber(r[7]); a[4] += 1
	end
	for _, slot in ipairs(slots) do local a = acc[slot]; local l, h = a.lo, a.hi
		table.insert(out, ("%s: distance %.0f -> %.0f (%+.0f%%), air %.1f -> %.1f, spins %.1f -> %.1f | paired difference / standard error: distance %.1f, air %.1f, spins %.1f"):format(slot, l[1] / l[4], h[1] / h[4], 100 * (h[1] / l[1] - 1), l[2] / l[4], h[2] / h[4], l[3] / l[4], h[3] / h[4], R.paired(a.pair, 1), R.paired(a.pair, 2), R.paired(a.pair, 3)))
	end
	return table.concat(out, "\n")
end
return R
