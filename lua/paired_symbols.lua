local formats = {
	a = "[|]", b = "【|】", g = "「|」", i = "『|』",
	j = "<|>", k = "《|》", q = "(|)", w = "（|）", z = "{|}",
	dy = "'|'", sy = '"|"', zs = "“|”", zd = "‘|’", fy = "`|`",
	md = "**|**", it = "*|*", st = "~~|~~", ln = "`|`", cb = "```|```",
}

return function(key, env)
	if key:release() then
		return 2
	end

	local ctx = env.engine.context
	local name = key:repr()
	if ctx:get_option("ascii_mode") or env.raw ~= ctx.input then
		env.raw, env.code = nil, nil
	end

	if name == "Control+backslash" then
		if env.raw then
			env.raw, env.code = nil, nil
			return 1
		end
		local cand = ctx:get_selected_candidate()
		if not ctx:get_option("ascii_mode") and ctx:has_menu() and cand and cand._end == #ctx.input
			and ctx.caret_pos == #ctx.input and ctx.composition:back():has_tag("abc") then
			env.raw, env.code = ctx.input, ""
			return 1
		end
	end

	if not env.raw then
		return 2
	end

	if name == "Escape" then
		env.raw, env.code = nil, nil
		return 1
	elseif name == "BackSpace" then
		if env.code == "" then
			env.raw, env.code = nil, nil
		else
			env.code = env.code:sub(1, -2)
		end
		return 1
	elseif name == "space" or name == "Return" then
		local format = formats[env.code]
		if format then
			local left, right = format:match("^(.-)|(.*)$")
			local text = ctx:get_commit_text()
			env.raw, env.code = nil, nil
			ctx:clear()
			env.engine:commit_text(left .. text .. right)
			return 1
		end
	elseif name:match("^[a-z]$") then
		local code = env.code .. name
		for format in pairs(formats) do
			if format:sub(1, #code) == code then
				env.code = code
				return 1
			end
		end
	end

	-- 未识别的格式按原输入处理。
	local code = env.code
	env.raw, env.code = nil, nil
	if code ~= "" then
		ctx:push_input(code)
	end
	return 2
end
