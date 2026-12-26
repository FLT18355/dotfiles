#!/usr/bin/env python3
import sys
import os
import urllib.request
import hashlib
import tempfile
import tarfile
from pathlib import Path

# _style.py 在 scripts/lib/ 下喵~ 补上模块搜索路径
sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "lib"))
from _style import console, header, step, path, dim, done, make_progress

REPO = "Gaurav-Gosain/tuios"
PROXY = "https://v4.gh-proxy.org/"
TARGET_ARCH = "Linux_arm64"
INSTALL_DIR = Path.home() / ".local" / "bin"
TARGET_BIN = INSTALL_DIR / "tuios"
TIMEOUT = 20


def url_with_proxy(raw: str) -> str:
    if not PROXY:
        return raw
    base = PROXY.rstrip("/")
    return f"{base}/{raw}"


def get_url(url: str):
    req = urllib.request.Request(
        url,
        headers={"User-Agent": "tuios-installer"}
    )
    with urllib.request.urlopen(req, timeout=TIMEOUT) as resp:
        return resp.read()


def download_file(url: str, dest: Path):
    req = urllib.request.Request(
        url,
        headers={"User-Agent": "tuios-installer"}
    )
    with urllib.request.urlopen(req, timeout=TIMEOUT) as resp:
        total_size = int(resp.info().get("Content-Length", 0))
        with make_progress() as progress:
            task = progress.add_task("下载中...", total=total_size, filename="tuios")
            with dest.open("wb") as f:
                while chunk := resp.read(8192):
                    f.write(chunk)
                    progress.update(task, advance=len(chunk))


def sha256_file(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as f:
        for block in iter(lambda: f.read(1 << 20), b""):
            h.update(block)
    return h.hexdigest()


def main():
    header("tuios updater", f"从 {REPO} 同步最新版本喵~")
    step(f"获取 {dim(REPO)} 最新 release …", "info")
    api_url = url_with_proxy(f"https://api.github.com/repos/{REPO}/releases/latest")
    try:
        raw = get_url(api_url)
        import json
        meta = json.loads(raw.decode("utf-8"))
    except Exception as e:
        step(f"获取 release 失败: {e}", "err")
        sys.exit(1)

    tag = meta.get("tag_name", "unknown")
    tar_url: str | None = None
    checksum_url: str | None = None

    for asset in meta.get("assets", []):
        name = asset.get("name", "")
        if f"_{TARGET_ARCH}.tar.gz" in name:
            tar_url = asset["browser_download_url"]
        elif name == "checksums.txt":
            checksum_url = asset["browser_download_url"]

    if not tar_url:
        step(f"找不到包含 _{TARGET_ARCH}.tar.gz 的压缩包", "err")
        sys.exit(1)

    accel_tar = url_with_proxy(tar_url)
    step(f"最新版本: {tag}")
    step(f"下载: {path(accel_tar)}", "info")

    INSTALL_DIR.mkdir(parents=True, exist_ok=True)

    with tempfile.NamedTemporaryFile(suffix=".tar.gz", delete=False) as tmp_tar:
        tmp_tar_path = Path(tmp_tar.name)
        try:
            download_file(accel_tar, tmp_tar_path)

            expected_hash: str | None = None
            if checksum_url:
                step("校验 SHA256 …", "warn")
                try:
                    cs_raw = get_url(url_with_proxy(checksum_url)).decode("utf-8")
                    tar_name = tar_url.split("/")[-1]
                    for line in cs_raw.splitlines():
                        parts = line.split()
                        if len(parts) >= 2 and parts[1] == tar_name:
                            expected_hash = parts[0]
                            break
                except Exception as e:
                    step(f"无法拉取 checksums.txt: {e}", "err")

            # 拿不到校验值就中止（以前是警告后继续安装，等于校验可被绕过）
            if not expected_hash:
                if os.environ.get("ALLOW_UNVERIFIED") == "1":
                    step("未取得 SHA256，按 ALLOW_UNVERIFIED=1 继续安装", "warn")
                else:
                    raise Exception(
                        "没有可用的 SHA256 校验值，已中止安装"
                        "（确认无风险可设 ALLOW_UNVERIFIED=1）"
                    )
            else:
                actual = sha256_file(tmp_tar_path)
                if actual != expected_hash:
                    raise Exception(f"SHA256 不匹配！\n期望: {expected_hash}\n实际: {actual}")
                step("SHA256 校验通过")

            with tempfile.TemporaryDirectory() as extract_dir:
                extract_path = Path(extract_dir)
                with tarfile.open(tmp_tar_path, "r:gz") as tf:
                    if sys.version_info >= (3, 12):
                        tf.extractall(extract_path, filter="data")
                    else:
                        tf.extractall(extract_path)

                bin_candidate = extract_path / "tuios"
                if not bin_candidate.exists():
                    step("在压缩包里找不到 tuios 二进制", "err")
                    sys.exit(1)

                bin_candidate.chmod(0o755)
                bin_candidate.replace(TARGET_BIN)

            step(f"安装完成 → {path(TARGET_BIN)}")
            step(f"确认 {path('~/.local/bin')} 在 PATH，然后运行 {dim('tuios')}", "info")
            done("更新完成啦~")

        finally:
            if tmp_tar_path.exists():
                tmp_tar_path.unlink()
