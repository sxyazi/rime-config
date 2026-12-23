function date_translator(input, seg)
	if input == "rq" then
		--- Candidate(type, start, end, text, comment)
		yield(Candidate("date", seg.start, seg._end, os.date("%Y-%m-%d"), ""))
		yield(Candidate("date", seg.start, seg._end, os.date("%Y/%m/%d"), ""))
		yield(Candidate("date", seg.start, seg._end, os.date("%m-%d"), ""))
	elseif input == "sj" then
		--- Candidate(type, start, end, text, comment)
		yield(Candidate("time", seg.start, seg._end, os.date("%H:%M"), ""))
		yield(Candidate("time", seg.start, seg._end, os.date("%H:%M:%S"), ""))
	elseif input == "xq" then
		local weekdays = { "日", "一", "二", "三", "四", "五", "六" }
		local weekday = weekdays[os.date("%w") + 1]
		yield(Candidate("week", seg.start, seg._end, "周" .. weekday, ""))
		yield(Candidate("week", seg.start, seg._end, "星期" .. weekday, ""))
	end
end

-- shang 上 商：当 [拼音=英文] 时将中文前移
function cn_first(input, env)
	local i = 0
	local rest = {}
	local typ = env.engine.context.input

	for cand in input:iter() do
		if i < 2 and cand.text ~= typ and cand.preedit == typ then
			yield(cand)
			i = i + 1
		else
			rest[#rest + 1] = cand
		end
	end

	for _, cand in ipairs(rest) do
		yield(cand)
	end
end

-- 根据首字母自动转换单词为大写
-- true => true / True => True / TRue => TRUE
function auto_capitalize(input, env)
	local typ = env.engine.context.input
	local len = #typ

	if len < 2 or not typ:find("^%u") then
		for cand in input:iter() do
			yield(cand)
		end
		return
	end

	local lower = typ:lower()
	local uppercase = typ:find("^%u%u")
	for cand in input:iter() do
		if lower ~= cand.text:lower() then
			yield(cand)
		elseif uppercase then
			local text = cand.text:upper()
			yield(Candidate(cand.type, 0, len, text, cand.comment))
		else
			local text = cand.text:sub(1, 1):upper() .. cand.text:sub(2)
			yield(Candidate(cand.type, 0, len, text, cand.comment))
		end
	end
end
