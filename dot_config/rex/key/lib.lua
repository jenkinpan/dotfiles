-- 共享工具：终端块定位与浮动层
local M = {}

M.TERMINAL = "com.superlogical.terminal"
M.SHELL = M.TERMINAL .. ".shell"

-- 把 file:// URL 转成本地路径；已是普通路径或未知形式则原样返回
function M.url_to_path(u)
	if type(u) == "string" and u:sub(1, 7) == "file://" then
		u = u:gsub("^file://[^/]*", ""):gsub("%%(%x%x)", function(h)
			return string.char(tonumber(h, 16))
		end)
	end
	return u
end

-- 会话里按标签找已开的块，返回 { block_id, layer_id }
local function find_labeled(label)
	local view = rex.session.view({})
	for _, w in ipairs(view and view.windows or {}) do
		for _, l in ipairs(w.layers or {}) do
			for _, b in ipairs(l.blocks or {}) do
				if b.label == label then
					return { block_id = b.block_id, layer_id = l.layer_id }
				end
			end
		end
	end
end

-- 在浮动层打开命令；已有同标签的块则置顶、聚焦并报 already_open 提示。
-- opts: command、bounds、label，已经打开的提示语 already_open，
--       cwd 可以是函数，只在真正新建时求值。
function M.open_float_or_focus(opts)
	local existing = opts.label ~= nil and find_labeled(opts.label)
	if existing then
		if existing.layer_id then
			rex.session.raise_layer({ layer_id = existing.layer_id })
		end
		local _, ferr = rex.session.focus_block({ block_id = existing.block_id })
		if ferr ~= nil then
			error(ferr, 0)
		end
		error(opts.already_open or ("已经在 " .. opts.label .. " 里了"), 0)
	end

	-- 已开时焦点在它自己身上，跑着 TUI 的终端 pwd 会失败，所以推迟到这里才取
	local cwd = opts.cwd
	if type(cwd) == "function" then
		cwd = cwd()
	end

	local layer, err = rex.session.new_layer({
		bounds = opts.bounds,
		focus = true,
		-- layout block 节点本身支持 label，跟块一起原子创建
		layout = rex.layout.block({
			flavor = M.SHELL,
			options = { command = opts.command, cwd = cwd },
			label = opts.label,
		}),
	})
	if err ~= nil then
		error(err, 0)
	end
	return layer
end

return M
