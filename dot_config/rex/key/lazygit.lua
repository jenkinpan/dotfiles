local lib = require("key/lib")

-- 取当前终端所在目录（出错时抛出）
local function get_cwd(ctx)
	local p, perr = rex.block.call(lib.TERMINAL, "pwd", { block_id = ctx and ctx.block_id })
	if p == nil or p.pwd == nil or p.pwd == "" then
		error("no cwd: " .. tostring(perr or rex.json.encode(p)), 0)
	end
	return lib.url_to_path(p.pwd)
end

rex.action({
	name = "lazygit_float",
	title = "Lazygit",
	description = "在浮动层打开 lazygit；已打开则置顶并提示。",
	category = "Git",
	run = function(ctx, args)
		return lib.open_float_or_focus({
			command = { "lazygit" },
			cwd = function()
				return get_cwd(ctx)
			end,
			bounds = { 0.04, 0.04, 0.92, 0.88 },
			label = "lazygit",
			already_open = "lazygit已经打开了",
		})
	end,
})

rex.bind("ctrl+shift+g", "lazygit_float")
