local function setup_plugin(name, opts)
	local ok, plugin = pcall(require, name)
	if ok then
		pcall(function()
			plugin:setup(opts)
		end)
	end
end

setup_plugin("drag-badge")
setup_plugin("drag-resume")
setup_plugin("starship")

-- 给所有面板加圆角边框喵~
require("full-border"):setup {
	set = "rounded",
}

-- 文件列表显示 git 状态（linemode 右侧图标）喵~
require("git"):setup {
	order = 1500,
}

-- 书签插件 yamb 喵~
require("yamb"):setup {
	jump_notify = true,
}

function Linemode:size_and_mtime()
	local year = os.date("%Y")
	local time = (self._file.cha.mtime or 0) // 1

	if time > 0 and os.date("%Y", time) == year then
		time = os.date("%b %d %H:%M", time)
	else
		time = time and os.date("%b %d  %Y", time) or ""
	end

	local size = self._file:size()
	return ui.Line(string.format(" %s %s ", size and ya.readable_size(size) or "-", time))
end

local function row_width(file)
	return Entity:new(file):redraw():width() + Linemode:new(file):redraw():width()
end

local tab_build = Tab.build
function Tab:build()
	local chunks = self._chunks
	-- Leave hidden/maximized layouts from toggle-pane alone.
	if chunks[1].w > 0 and chunks[2].w > 0 and chunks[3].w > 0 then
		local parent = self._tab.parent
		local hovered = parent and parent.hovered
		local parent_width = hovered and row_width(hovered) + 1 or 0
		local current_width = 0
		for _, file in ipairs(self._tab.current.window) do
			current_width = math.max(current_width, row_width(file) + 2)
		end

		local width = self._area.w
		local preview_min = math.min(24, math.floor(width / 4))
		parent_width = parent and math.min(math.max(12, parent_width), math.floor(width * 0.3)) or 0
		current_width = math.min(math.max(24, current_width), width - parent_width - preview_min)
		self._chunks = ui.Layout()
			:direction(ui.Layout.HORIZONTAL)
			:constraints({
				ui.Constraint.Length(parent_width),
				ui.Constraint.Length(current_width),
				ui.Constraint.Fill(1),
			})
			:split(self._area)
	end
	return tab_build(self)
end

Status:children_add(function(self)
	local h = self._current.hovered
	if h and h.link_to then
		return " -> " .. tostring(h.link_to)
	else
		return ""
	end
end, 3300, Status.LEFT)


-- 启动时自动开第二个标签页喵~（在同一个当前目录）
ya.emit("tab_create", { current = true })
