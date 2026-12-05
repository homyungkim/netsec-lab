#!/usr/bin/env python3
"""실습 10 (6단계 뒤): 탐지율·오탐률 두 숫자를 혼동 행렬과 정밀도·재현율로 다시 읽는다.

  python3 /lab/labs/ch10/metrics.py /captures/ch10 C --model knn
  python3 /lab/labs/ch10/metrics.py /captures/ch10 C --model rf

knn, lof, iforest 는 anomaly.py 와 같은 특징·경계로 판정하고, rf 는 train.py 와 같은 모델이다.
rf 는 학습 자료(B)로 잰 탐지율, 5겹 교차 검증 탐지율, 처음 보는 구간의 혼동 행렬을 나란히 찍어
과적합과 '정확도의 함정'을 보여 준다. 양성(positive)은 공격이다.
"""
import argparse, pathlib, numpy as np, pandas as pd
from sklearn.ensemble import IsolationForest, RandomForestClassifier
from sklearn.neighbors import LocalOutlierFactor, NearestNeighbors
from sklearn.preprocessing import StandardScaler
from sklearn.model_selection import cross_val_predict
from sklearn.metrics import confusion_matrix, precision_score, recall_score, f1_score, accuracy_score

ap = argparse.ArgumentParser()
ap.add_argument("root", nargs="?", default="/captures/ch10")
ap.add_argument("parts", nargs="*", default=["C"])
ap.add_argument("--model", choices=["knn", "lof", "iforest", "rf"], default="knn")
ap.add_argument("--floor", type=float, default=3.0)   # kNN 경계 거리의 최소값(anomaly.py와 같다)
a = ap.parse_args()
root = pathlib.Path(a.root)

def load(part):   # train.py·anomaly.py 와 같은 규칙으로 읽고 라벨을 붙인다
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
    for st in ["SF", "S0", "REJ", "RSTO", "RSTR"]:
        df["st_" + st] = (df["conn_state"] == st).astype(int)
    sport = pd.to_numeric(df["id.orig_p"], errors="coerce").fillna(0)
    df["attack"] = ((df["id.orig_h"] == "203.0.113.10") |
                    (df["id.resp_h"] == "203.0.113.20") |
                    sport.between(20000, 20099)).astype(int)
    return df

def show(name, y, pred):
    tn, fp, fn, tp = confusion_matrix(y, pred, labels=[0, 1]).ravel()
    print(f"{name}")
    print(f"              예측 정상  예측 공격")
    print(f"  실제 정상   {tn:>8}  {fp:>8}")
    print(f"  실제 공격   {fn:>8}  {tp:>8}")
    p = precision_score(y, pred, zero_division=0); r = recall_score(y, pred, zero_division=0)
    f = f1_score(y, pred, zero_division=0); acc = accuracy_score(y, pred)
    ptxt = f"{p:.1%}" if tp + fp else "정의 안 됨(공격 판정 0건)"
    print(f"  정확도 {acc:.1%}  정밀도 {ptxt}  재현율 {r:.1%}  F1 {f:.2f}")

A = load("A")
if a.model == "rf":
    FEATS = ["duration", "orig_bytes", "resp_bytes", "orig_pkts", "resp_pkts", "dport",
             "st_SF", "st_S0", "st_REJ", "st_RSTO", "st_RSTR"]
    B = load("B")
    clf = RandomForestClassifier(n_estimators=200, random_state=7)
    cv = cross_val_predict(clf, B[FEATS], B["attack"], cv=5)
    clf.fit(B[FEATS], B["attack"])
    print(f"[rf] B 학습 자료로 잰 탐지율 {recall_score(B['attack'], clf.predict(B[FEATS])):.1%}, "
          f"5겹 교차 검증 탐지율 {recall_score(B['attack'], cv):.1%}")
    for p in a.parts:
        df = load(p)
        show(f"[rf] 구간 {p}", df["attack"].values, clf.predict(df[FEATS]))
else:
    known_dst, known_port = set(A["id.resp_h"]), set(A["dport"])
    def feats(df):
        inside = df["id.orig_h"].str.startswith("10.20.30.")
        return np.c_[np.log1p(df["duration"]), np.log1p(df["orig_bytes"]), np.log1p(df["resp_bytes"]),
                     np.log1p(df["orig_pkts"]), np.log1p(df["resp_pkts"]),
                     (df["conn_state"] != "SF").astype(int),
                     (~df["dport"].isin(known_port)).astype(int),
                     (inside & ~df["id.resp_h"].isin(known_dst)).astype(int)]
    XA = feats(A)
    if a.model == "iforest":
        m = IsolationForest(n_estimators=200, random_state=7).fit(XA); score = lambda X, train=False: m.score_samples(X)
    else:
        sc = StandardScaler().fit(XA); sc.scale_[sc.scale_ == 0] = 1.0
        ZA = sc.transform(XA)
        if a.model == "knn":
            nn = NearestNeighbors(n_neighbors=5).fit(ZA)
            def score(X, train=False):
                d, _ = nn.kneighbors(sc.transform(X), n_neighbors=6 if train else 5)
                return -(d[:, 1:] if train else d).mean(axis=1)
        else:
            m = LocalOutlierFactor(n_neighbors=20, novelty=True).fit(ZA)
            score = lambda X, train=False: m.score_samples(sc.transform(X))
    thr = np.percentile(score(XA, train=True), 1)
    if a.model == "knn":
        thr = min(thr, -a.floor)
    for p in a.parts:
        df = load(p)
        show(f"[{a.model}] 구간 {p}", df["attack"].values, (score(feats(df)) < thr).astype(int))
