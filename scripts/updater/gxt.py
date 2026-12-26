#!/usr/bin/env python3
import sys
import urllib.request
import json
import hashlib
import tarfile
import tempfile
import shutil
from pathlib import Path

# _style.py 在 scripts/lib/ 下喵~ 补上模块搜索路径
sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "lib"))
from _style import console, header, step, path, dim, done, make_progress

REPO = "FLT18355/gitx-tui"
PROXY = "https://v4.gh-proxy.org/" # 如果不需要代理，可以换成 ""
TARGET_ARCH = "aarch64-unknown-linux-gnu.tar.gz"
INSTALL_DIR = Path.home() / ".local" / "bin"
TARGET_FILE = INSTALL_DIR / "gxt"

def main():
    header("gxt updater", f"从 {REPO} 同步最新版本喵~")
    step(f"正在获取 {dim(REPO)} 的最新版本信息...", "info")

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
    checksum_url = None

    for asset in data.get("assets", []):
        name = asset.get("name", "")
        if name.endswith(TARGET_ARCH):
            download_url = asset.get("browser_download_url")
        elif name == "SHA256SUMS":
            checksum_url = asset.get("browser_download_url")

    if not download_url:
        step(f"未找到适用于 {TARGET_ARCH} 的下载包。", "err")
        sys.exit(1)

    accel_url = f"{PROXY}{download_url}" if PROXY else download_url
    step(f"找到最新版本: {tag_name}")
    step(f"下载地址: {path(accel_url)}", "info")

    INSTALL_DIR.mkdir(parents=True, exist_ok=True)

    step("开始下载...", "warn")
    try:
        req = urllib.request.Request(accel_url, headers={"User-Agent": "Python-Updater"})
        with urllib.request.urlopen(req) as response:
            total_size = int(response.info().get("Content-Length", 0))

            with make_progress() as progress:
                task = progress.add_task("下载中...", total=total_size, filename="gxt.tar.gz")

                with tempfile.NamedTemporaryFile(delete=False, suffix=".tar.gz") as tmp_file:
                    tmp_path = Path(tmp_file.name)
                    while True:
                        chunk = response.read(8192)
                        if not chunk:
                            break
                        tmp_file.write(chunk)
                        progress.update(task, advance=len(chunk))

        if checksum_url:
            step("正在校验 SHA256...", "warn")
            checksum_accel_url = f"{PROXY}{checksum_url}" if PROXY else checksum_url
            req_checksum = urllib.request.Request(checksum_accel_url, headers={"User-Agent": "Python-Updater"})
            with urllib.request.urlopen(req_checksum) as resp:
                checksums = resp.read().decode('utf-8')

            expected_hash = None
            for line in checksums.splitlines():
                # 你的截图里包名是 gxt-0.3.4-aarch64...
                if "aarch64-unknown-linux-gnu.tar.gz" in line:
                    expected_hash = line.split()[0]
                    break

            if expected_hash:
                h = hashlib.sha256()
                with open(tmp_path, "rb") as f:
                    for chunk in iter(lambda: f.read(1 << 20), b""):
                        h.update(chunk)
                actual_hash = h.hexdigest()

                if actual_hash != expected_hash:
                    raise Exception(f"SHA256 校验失败: 期望 {expected_hash}, 实际 {actual_hash}")
                step("SHA256 校验通过")

        step("正在解压并提取文件...", "warn")
        tmp_target = TARGET_FILE.with_name(TARGET_FILE.name + ".tmp")
        with tarfile.open(tmp_path, "r:gz") as tar:
            gxt_member = None
            for member in tar.getmembers():
                if member.isfile() and (member.name.endswith("/gxt") or member.name == "gxt"):
                    gxt_member = member
                    break

            if not gxt_member:
                raise Exception("压缩包中未找到 gxt 可执行文件")

            with tar.extractfile(gxt_member) as source:
                with open(tmp_target, "wb") as target:
                    shutil.copyfileobj(source, target)

        tmp_target.chmod(0o755)
        tmp_target.replace(TARGET_FILE)
        step(f"安装成功! 已安装到: {path(TARGET_FILE)}")
        step(f"提示: 确保 {path('~/.local/bin')} 在你的 PATH 中，然后运行 {dim('gxt')} 即可。", "info")
        done("更新完成啦~")

    except Exception as e:
        step(f"操作失败: {e}", "err")
        sys.exit(1)
    finally:
        if 'tmp_path' in locals() and tmp_path.exists():
            tmp_path.unlink()
        if 'tmp_target' in locals() and tmp_target.exists():
            tmp_target.unlink()

if __name__ == "__main__":
    main()
