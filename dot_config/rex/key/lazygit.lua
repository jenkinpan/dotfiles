local lib = require("key/lib")

local LAZYGIT_LABEL = "lazygit"

-- 取当前终端所在目录（出错时抛出）
local function get_cwd(ctx)
	local p, perr = rex.block.call(lib.TERMINAL, "pwd", { block_id = ctx and ctx.block_id })
	if p == nil then
		error("pwd failed: " .. tostring(perr), 0)
	end
	if p.pwd == nil or p.pwd == "" then
		error("no cwd, pwd returned: " .. rex.json.encode(p), 0)
	end
	return lib.url_to_path(p.pwd)
end

rex.action({
	name = "lazygit_float",
	title = "Lazygit",
	description = "在浮动层打开 lazygit；已打开则置顶并提示。",
	category = "Git",
	run = function(ctx, args)
		local layer, err = lib.open_float_or_focus({
			command = { "lazygit" },
			-- 已开时焦点在 lazygit 自己身上，pwd 拿不到目录，所以推迟到真正新建时再取
			cwd = function()
				return get_cwd(ctx)
			end,
			bounds = { 0.04, 0.04, 0.92, 0.88 },
			label = LAZYGIT_LABEL,
			already_open = "lazygit已经打开了",
		})
		if err ~= nil then
			error(err, 0)
		end
		return layer
	end,
})

rex.bind("ctrl+shift+g", "lazygit_float")
