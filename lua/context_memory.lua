local memory = require("memory")
local M = {}
local records, loaded, path = {}, false, nil

local function han(text, max)
	local len = utf8.len(text)
	if not len or len == 0 or len > max then return false end
	for _, c in utf8.codes(text) do
		if c < 0x3400 or c > 0x9fff then
			if c < 0x20000 or c > 0x323af then return false end
		end
	end
	return true
end

local function key(schema, prev, raw)
	if #schema > 32 or not schema:match("^[%w_-]+$") then return end
	if #raw > 16 or not raw:match("^[a-z]+$") or not han(prev, 8) then return end
	return schema .. "\t" .. prev .. "\t" .. raw
end

local function context_key(ctx, schema)
	if ctx:get_option("ascii_mode") or ctx:get_option("dumb") then return end
	return key(schema, ctx.commit_history:latest_text(), ctx.input)
end

local function eligible(cand, raw)
	return cand and cand.start == 0 and cand._end == #raw
		and (cand.type == "phrase" or cand.type == "user_phrase") and han(cand.text, 16)
end

local function parse(line)
	local stamp, schema, prev, raw, text = line:match("^(%d+)\t([%w_-]+)\t([^\t]+)\t([a-z]+)\t([^\t]+)$")
	local k = schema and key(schema, prev, raw)
	if k and han(text, 16) then return tonumber(stamp), k, text end
end

local function load()
	if loaded then return end
	loaded = true
	local dir = rime_api.get_user_data_dir()
	if not dir or dir == "" then return end
	path = dir .. "/context_memory.tsv"
	if memory.load(path, 192, records, parse) == "io" then path = nil end
end

local function select_candidate(c, env)
	local k = context_key(c, env.schema)
	local seg = c.composition:back()
	local cand = c:get_selected_candidate()
	if k and seg and seg.selected_index > 0 and eligible(cand, c.input) then
		return { key = k, text = cand.text, value = cand.text }
	end
end

function M.init(env)
	load()
	memory.bind(env, records, path, context_key, select_candidate)
end

M.fini = memory.unbind

function M.func(input, env)
	local ctx = env.engine.context
	local k = next(records) and context_key(ctx, env.schema)
	local text = memory.get(records, k)
	if not text then
		for cand in input:iter() do yield(cand) end
		return
	end

	local iter, state = input:iter()
	local pending = {}
	for cand in iter, state do
		local valid = eligible(cand, ctx.input)
		if valid and cand.text == text then
			yield(cand)
			break
		end
		pending[#pending + 1] = cand
		if not valid or #pending >= 32 then break end
	end
	for _, c in ipairs(pending) do yield(c) end
	for cand in iter, state do yield(cand) end
end

return M
