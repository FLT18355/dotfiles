#!/usr/bin/env python3
import json
import shutil
from pathlib import Path

def main():
    src = Path.home() / ".config/opencode/opencode.json"
    dst = Path("./config/opencode/opencode.json")

    if not src.exists():
        print(f"[ERROR] Source not found: {src}")
        return

    # 读取并移除 provider / providers
    with src.open("r", encoding="utf-8") as f:
        cfg = json.load(f)
    cfg.pop("provider", None)
    cfg.pop("providers", None)

    # 确保目标目录存在
    dst.parent.mkdir(parents=True, exist_ok=True)

    # 写入处理后的配置
    with dst.open("w", encoding="utf-8") as f:
        json.dump(cfg, f, indent=2, ensure_ascii=False)

    print(f"[OK] Processed & saved to {dst} (removed provider/providers)")

if __name__ == "__main__":
    main()
