local lib = require("key/lib")

rex.action({
	name = "btop_float",
	title = "Floating btop",
	description = "在浮动层打开 btop 系统监控；已打开则置顶并提示。",
	category = "System",
	run = function(ctx, args)
		local layer, err = lib.open_float_or_focus({
			command = { "btop" },
			bounds = { 0.1, 0.1, 0.8, 0.8 },
			label = "btop",
			already_open = "btop 已经打开了哦",
		})
		if err ~= nil then
			error(err, 0)
		end
		return layer
	end,
})

rex.bind("cmd+shift+b", "btop_float")
