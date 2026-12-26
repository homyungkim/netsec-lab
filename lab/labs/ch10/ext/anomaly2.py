#!/usr/bin/env python3
"""과제 10-2 풀이: anomaly.py에 요청 URI 길이 특징을 더한 것.
 정상 구간(A)만 보고 '평소와 다른 플로우'를 찾는 비지도 이상 탐지.
공격 예시 없이 학습하므로, 처음 보는 유형의 공격도 잡을 수 있는지 본다.

  python3 /lab/labs/ch10/ext/anomaly2.py /captures/ch10 [B C D ...]

특징은 플로우 하나의 크기·상태에 '내부 PC가 평소 가지 않던 목적지인가'를 더했다.
라벨은 평가에만 쓴다(학습에는 쓰지 않는다).
"""
import sys, pathlib, argparse, numpy as np, pandas as pd
from sklearn.ensemble import IsolationForest
from sklearn.neighbors import LocalOutlierFactor, NearestNeighbors
from sklearn.preprocessing import StandardScaler

ap = argparse.ArgumentParser()
ap.add_argument("root", nargs="?", default="/captures/ch10")
ap.add_argument("parts", nargs="*", default=["B", "C"])
ap.add_argument("--model", choices=["iforest", "knn", "lof"], default="iforest")
ap.add_argument("--floor", type=float, default=3.0)   # kNN 경계 거리의 최소값
a = ap.parse_args()
root, parts = pathlib.Path(a.root), a.parts

def uri_len(part):   # http.log에서 연결(uid)마다 가장 긴 요청 URI의 길이를 얻는다
    f, cols, best = root / part / "http.log", None, {}
    if not f.exists():
        sys.exit(f"{f}가 없다. Zeek로 {part}.pcap을 다시 처리한다.")
    for line in f.read_text(errors="replace").splitlines():
        if line.startswith("#fields"):
            cols = line.split("\t")[1:]
        elif not line.startswith("#"):
            r = dict(zip(cols, line.split("\t")))
            best[r["uid"]] = max(best.get(r["uid"], 0), len(r["uri"]))
    return best

def load(part):   # train.py의 load()와 같은 규칙으로 conn.log를 읽고 라벨을 붙인다
    cols, rows = None, []
    for line in (root / part / "conn.log").read_text().splitlines():
        if line.startswith("#fields"):
            cols = line.split("\t")[1:]
        elif not line.startswith("#"):
            rows.append(line.split("\t"))
    df = pd.DataFrame(rows, columns=cols)
    for c in ["duration", "orig_bytes", "resp_bytes", "orig_pkts", "resp_pkts"]:
        df[c] = pd.to_numeric(df[c].replace("-", "0"), errors="coerce").fillna(0)
    df["dport"] = pd.to_numeric(df["id.resp_p"], errors="coerce").fillna(0)
    sport = pd.to_numeric(df["id.orig_p"], errors="coerce").fillna(0)
    df["attack"] = ((df["id.orig_h"] == "203.0.113.10") |
                    (df["id.resp_h"] == "203.0.113.20") |
                    sport.between(20000, 20099)).astype(int)   # 구간 D의 반출 연결 표시(evade.sh)
    df["uri_len"] = df["uid"].map(uri_len(part)).fillna(0)   # HTTP가 아닌 연결은 0
    return df

A = load("A")
known_dst = set(A["id.resp_h"])            # 평소 목적지 목록(기준선)
known_port = set(A["dport"])

def feats(df):
    inside = df["id.orig_h"].str.startswith("10.20.30.")
    X = np.c_[
        np.log1p(df["duration"]), np.log1p(df["orig_bytes"]), np.log1p(df["resp_bytes"]),
        np.log1p(df["orig_pkts"]), np.log1p(df["resp_pkts"]),
        (df["conn_state"] != "SF").astype(int),              # 정상 종료가 아닌 연결
        (~df["dport"].isin(known_port)).astype(int),         # 평소 안 쓰던 포트
        (inside & ~df["id.resp_h"].isin(known_dst)).astype(int),  # 내부 PC의 새 목적지
        np.log1p(df["uri_len"]),                             # 더한 특징: 요청 URI 길이
    ]
    return X

XA = feats(A)
if a.model == "iforest":
    m = IsolationForest(n_estimators=200, random_state=7).fit(XA)
    score = lambda X, train=False: m.score_samples(X)
else:   # 거리 기반: 특징마다 눈금을 맞춘 뒤 A의 정상 플로우와 얼마나 떨어졌는지 본다
    sc = StandardScaler().fit(XA)
    sc.scale_[sc.scale_ == 0] = 1.0          # A에서 늘 0이던 특징도 시험 때는 거리로 반영
    ZA = sc.transform(XA)
    if a.model == "knn":   # 가장 가까운 정상 플로우 5개까지의 평균 거리. 점수는 거리에 음수 부호를 붙인 값
        nn = NearestNeighbors(n_neighbors=5).fit(ZA)
        def score(X, train=False):   # A 자신을 잴 때는 자기 자신(거리 0)을 빼고 다섯 이웃을 본다
            d, _ = nn.kneighbors(sc.transform(X), n_neighbors=6 if train else 5)
            return -(d[:, 1:] if train else d).mean(axis=1)
    else:                  # LOF: 이웃 20개와 비교한 국소 밀도
        m = LocalOutlierFactor(n_neighbors=20, novelty=True).fit(ZA)
        score = lambda X, train=False: m.score_samples(sc.transform(X))
thr = np.percentile(score(XA, train=True), 1)   # A의 하위 1%를 경계로 삼는다
pct = thr
if a.model == "knn":   # A에서 시간이 튄 플로우 몇 개가 경계를 0 가까이 끌어내리지 않도록, 경계 거리를 최소 floor로 둔다
    thr = min(pct, -a.floor)
print(f"[{a.model}] 기준선: A 정상 플로우 {len(A)}개, 평소 목적지 {len(known_dst)}곳, 경계 점수 {thr:.3f}")
if thr != pct:
    print(f"    (A 하위 1% {pct:.3f}가 최소 거리 {a.floor:g}보다 가까워 {a.floor:g}을 씀)")

out = []
for p in parts:
    df = load(p)
    s = score(feats(df))
    flag = s < thr
    atk = df["attack"].values == 1
    tpr = flag[atk].mean() if atk.any() else 0.0
    fpr = flag[~atk].mean()
    print(f"{p}: 공격 플로우 {atk.sum()}개 중 {flag[atk].sum()}개 이상 판정 (탐지율 {tpr:.0%}), 정상 오탐률 {fpr:.1%}")
    # 공격 플로우를 목적지별로 묶어 무엇이 걸리고 무엇이 빠졌는지 본다
    g = df[atk].assign(flag=flag[atk]).groupby(["id.orig_h", "id.resp_h", "dport"])["flag"].agg(["size", "sum"])
    for (src, dst, port), r in g.sort_values("size", ascending=False).head(4).iterrows():
        print(f"    {src} -> {dst}:{int(port):<4} {int(r['size']):>4}개 중 {int(r['sum'])}개")
    out.append(f"{p} {tpr:.4f} {fpr:.4f}")
(root / f"result2_{a.model}.txt").write_text("\n".join(out) + "\n")
