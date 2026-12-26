# ============================================
# 私密密钥 · 绝不进仓库喵~
# ============================================
# 真实值放在 $HOME/.secrets/ 下（权限 600），这里只负责读进来。
# 读不到就安静跳过，别让 shell 启动报错。

if test -r $HOME/.secrets/copilot
    set -gx COPILOT_PROVIDER_API_KEY (string trim < $HOME/.secrets/copilot)
end

if test -r $HOME/.secrets/deepseek
    set -gx DEEPSEEK_API_KEY (string trim < $HOME/.secrets/deepseek)
end
