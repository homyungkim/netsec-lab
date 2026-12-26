#!/usr/bin/env python3
"""과제 10-1 풀이: train.py에 구간 D 평가와, C의 공격까지 배운 모델을 더한 것.
노골적 공격이 섞인 구간(B)으로 플로우 분류 모델(랜덤 포레스트)을 학습하고,
정상처럼 꾸민 공격 구간(C)에서 탐지율이 얼마나 떨어지는지 본다.
구간 A(정상만)는 오탐률을 재는 데 쓴다.

  python3 /lab/labs/ch10/ext/train_d.py /captures/ch10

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
                    (df["id.resp_h"] == "203.0.113.20") |
                    pd.to_numeric(df["id.orig_p"], errors="coerce").between(20000, 20099)).astype(int)   # 구간 D의 반출(evade.sh)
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

# 3) B로 학습한 모델을 D에 적용
D = load("D")
report("D 위장·우회 공격(B로 학습)", D["attack"].values, clf.predict(D[FEATS]))

# 4) B에 C의 공격 플로우를 더해 다시 학습하고 D에 적용
train = pd.concat([B, C[C["attack"] == 1]], ignore_index=True)
clf.fit(train[FEATS], train["attack"])
pred = clf.predict(D[FEATS])
report("D 위장·우회 공격(B+C공격 재학습)", D["attack"].values, pred)
atk = D["attack"].values == 1
exfil = atk & (D["id.orig_h"].values != "203.0.113.10")
print(f"    종류별: 반출 {pred[exfil].sum()}/{exfil.sum()}, 정찰 {pred[atk & ~exfil].sum()}/{(atk & ~exfil).sum()}")
report("A 정상 구간(재학습)", A["attack"].values, clf.predict(A[FEATS]))
