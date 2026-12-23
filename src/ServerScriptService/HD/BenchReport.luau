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
return R
