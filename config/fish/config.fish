# ============================================
# Fish 配置主入口 (v2.1)
# 配置已拆分到 conf.d/ 和 functions/
# ============================================
#
# conf.d/   - 环境变量、别名、缩写、插件初始化
# functions/ - 自定义函数

if status is-interactive
    # 主题只在这里选一次喵~ fish 4.x 不会把它持久化，所以每次启动都要跑
    # 但绝不能再在 conf.d 里重复调用，那会白白拖慢启动
    fish_config theme choose catppuccin-mocha
end
