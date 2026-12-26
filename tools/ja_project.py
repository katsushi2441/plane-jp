#!/usr/bin/env python3
"""プロジェクトの状態の名前を日本語にし、タイムゾーンを日本時間にする（Plane の公式 API だけを使う。標準ライブラリのみ）。

使い方:
  export PLANE_BASE_URL=https://plane.example.jp
  export PLANE_API_KEY=（プロフィール → 個人アクセストークンで作った値）
  python3 tools/ja_project.py <ワークスペースの URL の名前>            # 何が変わるかを出すだけ
  python3 tools/ja_project.py <ワークスペースの URL の名前> --apply     # 変える
  python3 tools/ja_project.py <ワークスペースの URL の名前> --project TENJI --apply   # 1つだけ

変えるのは、名前が初期値（Backlog・Todo・In Progress・Done・Cancelled）のままの状態だけ。自分で付けた名前は触らない。
サイクルを作ったあとにタイムゾーンを変えても、作ってあるサイクルの開始と終了の時刻は動かない。サイクルを作る前に動かす。
"""
import argparse, json, os, sys, urllib.error, urllib.request

STATES = {"Backlog": "あとで", "Todo": "未着手", "In Progress": "作業中", "Done": "完了", "Cancelled": "中止"}
TZ = "Asia/Tokyo"

def call(method, path, body=None):
    req = urllib.request.Request(
        os.environ["PLANE_BASE_URL"].rstrip("/") + "/api/v1/workspaces/" + path, method=method,
        data=json.dumps(body).encode() if body is not None else None,
        headers={"X-API-Key": os.environ["PLANE_API_KEY"], "Content-Type": "application/json"})
    try:
        with urllib.request.urlopen(req, timeout=30) as r:
            return json.load(r)
    except urllib.error.HTTPError as e:
        sys.exit(f"{method} {path}: HTTP {e.code} {e.read().decode(errors='replace')[:300]}")

def main():
    ap = argparse.ArgumentParser(description="状態の名前と時刻を日本向けにする")
    ap.add_argument("workspace"); ap.add_argument("--project", help="プロジェクトの識別子（例 TENJI）"); ap.add_argument("--apply", action="store_true")
    a = ap.parse_args()
    for k in ("PLANE_BASE_URL", "PLANE_API_KEY"):
        if not os.environ.get(k): sys.exit(f"{k} を設定してください")
    found = 0
    for p in call("GET", f"{a.workspace}/projects/?per_page=100")["results"]:
        if a.project and p["identifier"] != a.project: continue
        found += 1; base = f"{a.workspace}/projects/{p['id']}/"
        print(f"{p['identifier']} {p['name']}")
        if p.get("timezone") != TZ:
            print(f"  タイムゾーン: {p.get('timezone')} → {TZ}")
            if a.apply: call("PATCH", base, {"timezone": TZ})
        for s in call("GET", base + "states/?per_page=100")["results"]:
            if s["name"] in STATES:
                print(f"  状態: {s['name']} → {STATES[s['name']]}")
                if a.apply: call("PATCH", base + f"states/{s['id']}/", {"name": STATES[s["name"]]})
    if not found: sys.exit("対象のプロジェクトがありません")
    print("変えました。" if a.apply else "確認だけです。変えるときは --apply を付けてください。")

if __name__ == "__main__":
    main()
