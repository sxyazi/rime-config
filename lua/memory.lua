local M = {}
local ttl, capacity = 30 * 86400, 1024

local function valid_time(t, now)
	return t and t >= now - ttl and t <= now
end

local function prune(records, now, keep)
	local keys = {}
	for k, r in pairs(records) do
		if not valid_time(r.time, now) then
			records[k] = nil
		else
			keys[#keys + 1] = k
		end
	end
	if #keys <= capacity then return end
	table.sort(keys, function(a, b)
		if a == keep then return false end
		if b == keep then return true end
		local x, y = records[a].time, records[b].time
		return x < y or (x == y and a < b)
	end)
	for i = 1, #keys - capacity do records[keys[i]] = nil end
end

function M.read(file, limit)
	local f, _, errno = io.open(file, "rb")
	if not f then return nil, errno ~= 2 and "io" or nil end
	local size = f:seek("end")
	if not size or size > limit or not f:seek("set", 0) then
		f:close()
		return nil, "bounds"
	end
	local data = size == 0 and "" or f:read(size)
	local closed = f:close()
	if not data or not closed then return nil, "io" end
	return data
end

function M.load(path, row_limit, records, parse)
	local data, err = M.read(path, capacity * row_limit)
	if not data then return err end
	local now = os.time()
	for line in data:gmatch("([^\n]*)\n") do
		local t, k, value = parse(line)
		if k and valid_time(t, now) and (not records[k] or records[k].time <= t) then
			records[k] = { value = value, time = t }
		end
	end
	prune(records, now)
end

local function save(path, records)
	if not path then return end
	local tmp = path .. ".tmp"
	os.remove(tmp)
	local f = io.open(tmp, "wb")
	if not f then return end
	local lines = {}
	for k, r in pairs(records) do lines[#lines + 1] = r.time .. "\t" .. k .. "\t" .. r.value .. "\n" end
	local ok = f:write(table.concat(lines))
	local closed = f:close()
	if not ok or not closed or not os.rename(tmp, path) then os.remove(tmp) end
end

function M.get(records, k)
	local r = k and records[k]
	if r and not valid_time(r.time, os.time()) then records[k], r = nil, nil end
	return r and r.value
end

function M.bind(env, records, path, context_key, choose)
	local ctx = env.engine.context
	env.schema = env.engine.schema.schema_id
	env.selection = ctx.select_notifier:connect(function(c)
		env.selected = nil
		env.selected = choose(c, env)
	end, -1)
	env.commit = ctx.commit_notifier:connect(function(c)
		local s = env.selected
		env.selected = nil
		if not s or s.key ~= context_key(c, env.schema) or c:get_commit_text() ~= s.text then return end
		local now = os.time()
		records[s.key] = { value = s.value, time = now }
		prune(records, now, s.key)
		save(path, records)
	end, -1)
	env.update = ctx.update_notifier:connect(function() env.selected = nil end, -1)
end

function M.unbind(env)
	env.selection:disconnect()
	env.commit:disconnect()
	env.update:disconnect()
end

return M
