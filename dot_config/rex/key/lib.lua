-- 共享工具：终端块定位与浮动层
local M = {}

M.TERMINAL = "com.superlogical.terminal"
M.SHELL = M.TERMINAL .. ".shell"

-- 把 file:// URL 转成本地路径；已是普通路径或未知形式则原样返回
function M.url_to_path(u)
	if type(u) ~= "string" or u:sub(1, 7) ~= "file://" then
		return u
	end
	local path = u:gsub("^file://[^/]*", "")
	path = path:gsub("%%(%x%x)", function(h)
		return string.char(tonumber(h, 16))
	end)
	return path
end

-- 打开一个浮动层运行 shell 命令，返回 layer；失败时返回 nil 与错误信息。
-- opts: command（程序与参数列表）、bounds（窗口内 [x, y, w, h] 比例）、
--       cwd（可选工作目录）、label（可选块标签）
function M.open_float(opts)
	-- cwd 也可以是函数，推迟到真正新建时才求值
	local cwd = opts.cwd
	if type(cwd) == "function" then
		cwd = cwd()
	end

	local options = { command = opts.command }
	if cwd ~= nil then
		options.cwd = cwd
	end

	-- new_layer 的 layout block 节点本身支持 label，直接在这里设置，
	-- 省去一次 set_block_label 调用，标签与块一起原子地创建。
	local node = { flavor = M.SHELL, options = options }
	if opts.label ~= nil then
		node.label = opts.label
	end

	return rex.session.new_layer({
		bounds = opts.bounds,
		focus = true,
		layout = rex.layout.block(node),
	})
end

-- 会话里按标签找已开的块，返回 { block_id, layer_id }
local function find_labeled(label)
	local view, err = rex.session.view({})
	if err ~= nil or view == nil or view.windows == nil then
		return nil
	end
	for _, w in ipairs(view.windows) do
		for _, l in ipairs(w.layers or {}) do
			for _, b in ipairs(l.blocks or {}) do
				if b.label == label then
					return { block_id = b.block_id, layer_id = l.layer_id }
				end
			end
		end
	end
	return nil
end

-- 已有同标签的块 → 置顶、聚焦，并报 opts.already_open 的提示；
-- 否则按 open_float 新建，返回 layer，失败时返回 nil 与错误信息。
function M.open_float_or_focus(opts)
	if opts.label ~= nil then
		local existing = find_labeled(opts.label)
		if existing ~= nil then
			if existing.layer_id ~= nil then
				rex.session.raise_layer({ layer_id = existing.layer_id })
			end
			local _, ferr = rex.session.focus_block({ block_id = existing.block_id })
			if ferr ~= nil then
				return nil, ferr
			end
			error(opts.already_open or ("已经在 " .. opts.label .. " 里了"), 0)
		end
	end
	return M.open_float(opts)
end

return M
