#!/usr/bin/env python3
"""실습 10: 노골적 공격이 섞인 구간(B)으로 플로우 분류 모델(랜덤 포레스트)을 학습하고,
정상처럼 꾸민 공격 구간(C)에서 탐지율이 얼마나 떨어지는지 본다.
구간 A(정상만)는 오탐률을 재는 데 쓴다.

  python3 /lab/labs/ch10/train.py /captures/ch10

공격 플로우 정답(라벨)은 출발지·목적지로 붙인다. 실제 현장에는 이런 정답이 없다는 점이 토론 거리다.
"""
import sys, pathlib, pandas as pd
from sklearn.ensemble import RandomForestClassifier
from sklearn.model_selection import cross_val_predict

root = pathlib.Path(sys.argv[1] if len(sys.argv) > 1 else "/captures/ch10")

def load(part):
    f = root / part / "conn.log"
    cols = None
    rows = []
    for line in f.read_text().splitlines():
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
    df["attack"] = ((df["id.orig_h"] == "203.0.113.10") |
                    (df["id.resp_h"] == "203.0.113.20")).astype(int)
    return df

FEATS = ["duration", "orig_bytes", "resp_bytes", "orig_pkts", "resp_pkts", "dport",
         "st_SF", "st_S0", "st_REJ", "st_RSTO", "st_RSTR"]
A, B, C = load("A"), load("B"), load("C")
clf = RandomForestClassifier(n_estimators=200, random_state=7)

def report(name, y, pred):
    atk = y == 1
    tpr = pred[atk].mean() if atk.any() else 0.0
    fpr = pred[~atk].mean() if (~atk).any() else 0.0
    print(f"{name}: 공격 플로우 {atk.sum()}개 중 {pred[atk].sum()}개 탐지 (탐지율 {tpr:.0%}), 정상 오탐률 {fpr:.1%}")
    return tpr, fpr

# 1) B 안에서 5겹 교차 검증: 학습 때 본 유형의 공격은 잘 잡는다.
pred_b = cross_val_predict(clf, B[FEATS], B["attack"], cv=5)
tb, fb = report("B 노골적 공격(교차 검증)", B["attack"].values, pred_b)

# 2) B 전체로 학습한 모델을 A·C에 적용
clf.fit(B[FEATS], B["attack"])
_, fa = report("A 정상 구간", A["attack"].values, clf.predict(A[FEATS]))
tc, fc = report("C 위장 공격", C["attack"].values, clf.predict(C[FEATS]))

imp = sorted(zip(clf.feature_importances_, FEATS), reverse=True)[:4]
print("모델이 기댄 특징 상위 4개:", ", ".join(f"{n}({v:.2f})" for v, n in imp))
(root / "result_B.txt").write_text(f"{tb:.4f} {fb:.4f}\n")
(root / "result_C.txt").write_text(f"{tc:.4f} {fc:.4f}\n")
