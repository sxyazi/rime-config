local memory = require("memory")
local M = {}
local seeds, records, loaded, path = {}, {}, false, nil

local function raw_code(raw)
	return #raw <= 16 and raw:match("^[a-z]+$")
end

local function han(text, all)
	if not utf8.len(text) or text == "" then return false end
	for _, c in utf8.codes(text) do
		local found = c >= 0x3400 and c <= 0x9fff or c >= 0x20000 and c <= 0x323af or c >= 0xf900 and c <= 0xfaff
		if not all and found then return true end
		if all and not found then return false end
	end
	return all
end

local function key(schema, prior, raw)
	if #schema > 32 or not schema:match("^[%w_-]+$") or not raw_code(raw) then return end
	if prior ~= "han" and prior ~= "latin" and prior ~= "none" then return end
	return schema .. "\t" .. prior .. "\t" .. raw
end

local function context_key(ctx, schema)
	if ctx:get_option("ascii_mode") or ctx:get_option("dumb") then return end
	if not raw_code(ctx.input) then return end
	local prev = ctx.commit_history:latest_text()
	local prior = "none"
	if han(prev, true) then
		prior = "han"
	elseif prev:match("^[A-Za-z][A-Za-z]+$") then
		prior = "latin"
	end
	return key(schema, prior, ctx.input)
end

local function candidate_class(cand, raw, env)
	if not cand or cand.start ~= 0 or cand._end ~= #raw then return end
	if (cand.type == "phrase" or cand.type == "user_phrase") and han(cand.text, true) then return "han" end
	if cand.type == "table" and cand.text:lower() == raw then
		local phrase = cand:get_genuine():to_phrase()
		if phrase and phrase.lang_name == env.english then return "latin" end
	end
end

local function parse(line)
	local stamp, schema, prior, raw, lang = line:match("^(%d+)\t([%w_-]+)\t([a-z]+)\t([a-z]+)\t([a-z]+)$")
	local k = schema and key(schema, prior, raw)
	if k and (lang == "han" or lang == "latin") then return tonumber(stamp), k, lang end
end

local function load()
	if loaded then return end
	loaded = true
	local dir = rime_api.get_user_data_dir()
	if not dir or dir == "" then return end
	local seed = memory.read(dir .. "/language_seed.tsv", 4096)
	if seed then
		for raw in seed:gmatch("([^\n]*)\n") do
			if raw_code(raw) then seeds[raw] = true end
		end
	end
	path = dir .. "/language_preferences.tsv"
	if memory.load(path, 96, records, parse) then path = nil end
end

local function select_candidate(c, env)
	local k = context_key(c, env.schema)
	local seg = c.composition:back()
	if not k or not seg or seg.selected_index == 0 or seg.selected_index >= 32 then return end
	local cand = c:get_selected_candidate()
	local lang = candidate_class(cand, c.input, env)
	local first = candidate_class(seg:get_candidate_at(0), c.input, env)
	if lang and first and lang ~= first then
		return { key = k, text = cand.text, value = lang }
	end
end

function M.init(env)
	load()
	env.english = env.engine.schema.config:get_string("easy_en/dictionary")
	memory.bind(env, records, path, context_key, select_candidate)
end

M.fini = memory.unbind

local function seeded(input, raw)
	local function target(cand)
		return cand.type == "table" and cand.text:lower() == raw
	end
	local pending, done = {}, false
	for cand in input:iter() do
		if done then
			yield(cand)
		elseif han(cand.text, false) then
			for _, c in ipairs(pending) do if not target(c) then yield(c) end end
			yield(cand)
			for _, c in ipairs(pending) do if target(c) then yield(c) end end
			pending, done = {}, true
		else
			pending[#pending + 1] = cand
		end
	end
	for _, c in ipairs(pending) do yield(c) end
end

function M.func(input, env)
	local ctx = env.engine.context
	local raw = ctx.input
	local k = next(records) and context_key(ctx, env.schema)
	local wanted = memory.get(records, k)
	if not wanted then
		if seeds[raw] then seeded(input, raw) else for cand in input:iter() do yield(cand) end end
		return
	end

	local iter, state = input:iter()
	local pending = {}
	for cand in iter, state do
		local lang = candidate_class(cand, raw, env)
		if lang == wanted or (#pending == 0 and not lang) then
			yield(cand)
			break
		end
		pending[#pending + 1] = cand
		if #pending >= 32 then break end
	end
	for _, c in ipairs(pending) do yield(c) end
	for cand in iter, state do yield(cand) end
end

return M
