#!/usr/bin/env python3
import sys
import urllib.request
import json
import hashlib
from pathlib import Path

# _style.py 在 scripts/lib/ 下喵~ 补上模块搜索路径
sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "lib"))
from _style import console, header, step, path, dim, done, make_progress

REPO = "can1357/oh-my-pi"
PROXY = "https://v4.gh-proxy.org/"
# 注意这里去掉了 musl
TARGET_ASSET = "omp-linux-arm64"
INSTALL_DIR = Path.home() / ".local" / "bin"
TARGET_FILE = INSTALL_DIR / "omp"

def main():
    header("omp updater", f"从 {REPO} 同步最新版本喵~")
    step(f"正在获取 {dim(REPO)} 的最新版本信息...", "info")

    # 1. 获取最新 Release 信息
    api_url = f"{PROXY}https://api.github.com/repos/{REPO}/releases/latest"
    try:
        req = urllib.request.Request(api_url, headers={"User-Agent": "Python-Updater"})
        with urllib.request.urlopen(req) as response:
            data = json.loads(response.read().decode())
    except Exception as e:
        step(f"获取版本信息失败: {e}", "err")
        sys.exit(1)

    tag_name = data.get("tag_name", "Unknown")
    download_url = None
    asset_digest = None

    # 2. 精确解析下载链接
    for asset in data.get("assets", []):
        if asset.get("name") == TARGET_ASSET:
            download_url = asset.get("browser_download_url")
            asset_digest = asset.get("digest")  # 形如 sha256:...
            break

    if not download_url:
        step(f"未找到适用于 {TARGET_ASSET} 的下载包。", "err")
        sys.exit(1)

    accel_url = f"{PROXY}{download_url}"
    step(f"找到最新版本: {tag_name}")
    step(f"下载地址: {path(accel_url)}", "info")

    # 3. 确保安装目录存在
    INSTALL_DIR.mkdir(parents=True, exist_ok=True)

    # 4. 带进度条下载
    step("开始下载 (文件较大，约 206MB，请耐心等待)...", "warn")
    try:
        req = urllib.request.Request(accel_url, headers={"User-Agent": "Python-Updater"})
        with urllib.request.urlopen(req) as response:
            total_size = int(response.info().get("Content-Length", 0))

            with make_progress() as progress:
                task = progress.add_task("下载中...", total=total_size, filename="omp")

                # 下载到临时文件，防止断网破坏旧文件
                tmp_file_path = TARGET_FILE.with_suffix(".tmp")
                with open(tmp_file_path, "wb") as f:
                    while True:
                        chunk = response.read(1024 * 64) # 64KB 分块加速
                        if not chunk:
                            break
                        f.write(chunk)
                        progress.update(task, advance=len(chunk))

        # 5. 校验 sha256，防止中转站或链路被篡改
        step("正在校验 sha256...", "warn")
        if not asset_digest:
            raise Exception("该 Release 未提供 digest，无法校验，已中止")
        h = hashlib.sha256()
        with open(tmp_file_path, "rb") as f:
            for chunk in iter(lambda: f.read(1 << 20), b""):
                h.update(chunk)
        actual = "sha256:" + h.hexdigest()
        if actual != asset_digest:
            raise Exception(f"sha256 校验失败: 期望 {asset_digest}, 实际 {actual}")
        step("sha256 校验通过")

        # 6. 赋予执行权限，并原子替换
        tmp_file_path.chmod(0o755)
        tmp_file_path.replace(TARGET_FILE)

        step(f"更新成功! 已安装到: {path(TARGET_FILE)}")
        done("更新完成啦~")

    except Exception as e:
        step(f"下载失败: {e}", "err")
        if 'tmp_file_path' in locals() and tmp_file_path.exists():
            tmp_file_path.unlink()
        sys.exit(1)

if __name__ == "__main__":
    main()
