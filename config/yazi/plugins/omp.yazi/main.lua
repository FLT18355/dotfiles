-- omp.yazi: 在 yazi header 显示 oh-my-posh prompt
-- 基于 saumyajyoti/omp.yazi，改了几处：
--   * 只取第一行（去掉 oh-my-posh 的 prompt 符号行）
--   * 去掉 OSC 0 终端标题序列
--   * 传 --shell fish / --pwd，跟 fish 里的 prompt 保持一致
local save = ya.sync(function(st, cwd, output)
    if cx.active.current.cwd == Url(cwd) then
        st.output = output
        local render = ui.render or ya.render
        render()
    end
end)

local get_config = ya.sync(function(st)
    return st.config
end)

return {
    setup = function(st, args)
        Header:children_remove(1, Header.LEFT)
        Header:children_add(function(self)
            local output = st.output or ""
            -- 只取第一行（去掉 prompt 符号行）
            output = output:match("([^\n]*)\n?") or output
            -- 去掉 OSC 0 终端标题序列
            output = output:gsub("\27%][^\7]*\7", "")
            local line = ui.Line.parse(output)
            if self._area and line:width() > self._area.w then
                return ""
            end
            return line
        end, 1000, Header.LEFT)

        st.config = os.getenv("HOME") .. "/.config/oh-my-posh/config.json"
        if args ~= nil and args.config ~= nil then
            st.config = args.config
        end

        local callback = function()
            local cwd = cx.active.current.cwd
            if st.cwd ~= cwd then
                st.cwd = cwd
                -- `ya.emit` as of 25.5.28
                local emit = ya.emit or ya.manager_emit
                emit("plugin", { st._id, ya.quote(tostring(cwd), true) })
            end
        end

        ps.sub("cd", callback)
        ps.sub("tab", callback)
    end,

    entry = function(_, job)
        local cwd = job.args[1]
        local output = Command("oh-my-posh")
            :arg({
                "print",
                "primary",
                "--shell",
                "fish",
                "--no-status",
                "--pwd",
                cwd,
                "-c",
                get_config(),
            })
            :cwd(cwd)
            :output()
        if output then
            save(cwd, output.stdout)
        end
    end,
}
