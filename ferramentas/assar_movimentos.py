"""Transforma captura de movimento livre em trilhas para os bonecos chibi (poker/assets/movimentos/*.json).

Fontes: CMU Graphics Lab Motion Capture Database (mocap.cs.cmu.edu, uso livre) em BVH e Universal Animation Library
Standard, do Quaternius (CC0), exportada em posições de juntas. Uso:
  python ferramentas/assar_movimentos.py <pasta com .bvh> <ual.json>
Cada quadro (20 por segundo): quadril 3, corpo 4 (quaternion), cabeça 4, torção do peito 1, pés 2x3, mãos 2x3, cotovelos 2x3, ×1000.
"""
import json, os, sys
import numpy as np

FPS = 20
# nome: (fonte, começo, fim, repete, velocidade, vira para a frente pela média?)
CLIPES = {
    "twist": ("15_05", 110.4, 115.9, 1, 1.0, 0), "caldeirao": ("15_05", 117.2, 123.2, 1, 1.0, 0), "egipcio": ("15_05", 98.7, 103.2, 1, 1.0, 0),
    "mergulho": ("15_05", 106.0, 108.3, 1, 1.0, 0), "patinete": ("15_05", 134.2, 139.6, 1, 1.0, 1), "boxe": ("15_05", 153.8, 160.0, 1, 1.0, 1),
    "charme": ("113_04", 0.4, 7.0, 1, 1.0, 1), "corda": ("120_21", 9.0, 21.6, 1, 1.0, 1), "requebra": ("141_12", 0.6, 4.4, 1, 1.0, 1),
    "passarinho": ("143_34", 0.4, 6.0, 1, 1.0, 1), "macarena": ("143_35", 0.5, 9.6, 1, 1.0, 1), "lambada": ("55_02", 1.0, 17.5, 1, 1.0, 1),
    "salsa": ("60_01", 8.4, 18.2, 1, 1.0, 0), "cossaco": ("90_30", 4.5, 9.3, 1, 1.0, 1), "charleston": ("93_08", 0.2, 4.6, 1, 1.0, 1),
    "breque": ("85_14", 2.0, 8.4, 1, 0.95, 1), "chao": ("85_14", 13.2, 19.8, 1, 0.95, 0), "moinho": ("90_28", 2.0, 6.2, 0, 1.0, 0),
    "balanco": ("Dance_Loop", 0, 99, 2, 1.0, 1), "nadar": ("Swim_Fwd_Loop", 0, 99, 2, 1.0, 0), "sorrateiro": ("Crouch_Fwd_Loop", 0, 99, 2, 1.0, 0),
    "esteira": ("Sprint_Loop", 0, 99, 2, 1.0, 0), "magia": ("Spell_Simple_Idle_Loop", 0, 99, 2, 1.0, 0), "empurrar": ("Push_Loop", 0, 99, 2, 1.0, 0),
    "estrela": ("49_06", 0.9, 3.5, 0, 1.0, 0), "mortal": ("87_03", 0.75, 2.0, 0, 0.9, 0, 0.26), "gargalhada": ("79_70", 0.9, 5.7, 0, 1.0, 1),
    "aviao": ("111_02", 0.7, 3.2, 0, 1.0, 1), "cambalhota": ("Roll", 0, 99, 0, 1.0, 0), "chute": ("85_06", 4.7, 7.7, 0, 1.0, 0),
}


def rot(ax, a):
    c, s = np.cos(a), np.sin(a)
    o, u = np.zeros_like(a), np.ones_like(a)
    m = {"X": [[u, o, o], [o, c, -s], [o, s, c]], "Y": [[c, o, s], [o, u, o], [-s, o, c]], "Z": [[c, -s, o], [s, c, o], [o, o, u]]}[ax]
    return np.moveaxis(np.array(m), 2, 0)


def ler_bvh(f):
    """Posição e rotação no mundo de cada junta."""
    partes = open(f).read().split("MOTION")
    J, pil, cur = [], [], None
    for l in partes[0].splitlines():
        p = l.split()
        if not p:
            continue
        if p[0] in ("ROOT", "JOINT"):
            J.append([p[1], pil[-1] if pil else -1, None, []])
            cur = len(J) - 1
        elif p[0] == "End":
            cur = None
        elif p[0] == "{":
            pil.append(cur if cur is not None else -9)
        elif p[0] == "}":
            pil.pop()
        elif p[0] == "OFFSET" and cur is not None:
            J[cur][2] = np.array(list(map(float, p[1:])))
        elif p[0] == "CHANNELS":
            J[cur][3] = p[2:]
    li = partes[1].strip().splitlines()
    dt = float(li[1].split()[-1])
    D = np.array([list(map(float, x.split())) for x in li[2::2]])
    k, P, R = 0, {}, {}
    for n, pa, of, ch in J:
        r = np.tile(np.eye(3), (len(D), 1, 1))
        t = np.zeros((len(D), 3)) if len(ch) > 3 else np.tile(of, (len(D), 1))
        for c in ch:
            v = D[:, k]
            k += 1
            if "position" in c:
                t[:, "XYZ".index(c[0])] += v
            else:
                r = r @ rot(c[0], np.radians(v))
        if pa < 0:
            P[n], R[n] = t, r
        else:
            q = J[pa][0]
            P[n], R[n] = P[q] + np.einsum("nij,nj->ni", R[q], t), R[q] @ r
    return P, R["Head"], dt * 2


def norma(v):
    return v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-9)


def suave(a, sigma):
    """Média gaussiana no tempo (bordas repetidas)."""
    if sigma < 0.3:
        return a
    r = int(sigma * 3) + 1
    g = np.exp(-0.5 * (np.arange(-r, r + 1) / sigma) ** 2)
    g /= g.sum()
    b = np.concatenate([np.repeat(a[:1], r, 0), a, np.repeat(a[-1:], r, 0)])
    return np.stack([np.convolve(b[:, i], g, "valid") for i in range(a.shape[1])], 1)


def quat(m):
    """Matrizes → quaternions x, y, z, w sem saltos de sinal."""
    K = np.empty((len(m), 4, 4))
    for i in range(len(m)):
        a = m[i]
        K[i] = np.array([[a[0, 0] - a[1, 1] - a[2, 2], 0, 0, 0], [a[0, 1] + a[1, 0], a[1, 1] - a[0, 0] - a[2, 2], 0, 0],
                         [a[0, 2] + a[2, 0], a[1, 2] + a[2, 1], a[2, 2] - a[0, 0] - a[1, 1], 0], [a[2, 1] - a[1, 2], a[0, 2] - a[2, 0], a[1, 0] - a[0, 1], a[0, 0] + a[1, 1] + a[2, 2]]])
    q = np.linalg.eigh(K)[1][:, :, -1]
    for i in range(1, len(q)):
        if q[i] @ q[i - 1] < 0:
            q[i] = -q[i]
    return q


def assa(P, RH, dt, a, b, rep, vel, media, pulo=0.0):
    n = len(P["Hips"])
    chao_todo = min(P["LeftFoot"][:, 1].min(), P["RightFoot"][:, 1].min())
    perna = np.median(np.linalg.norm(P["LeftUpLeg"] - P["LeftLeg"], axis=1) + np.linalg.norm(P["LeftLeg"] - P["LeftFoot"], axis=1))
    t = np.arange(max(a, 0.0), min(b, (n - 1) * dt), vel / FPS)
    f = t / dt
    i0 = np.minimum(f.astype(int), n - 2)
    w = (f - i0)[:, None]
    M = np.diag([-1.0, 1.0, -1.0])   # a captura olha para +Z; o boneco para -Z
    P = {k: suave((v[i0] * (1 - w) + v[i0 + 1] * w) @ M, 0.6) for k, v in P.items()}
    RH = M @ RH[i0] @ M
    up = norma(P["Neck"] - P["Hips"])
    quadril, ombro = norma(P["RightUpLeg"] - P["LeftUpLeg"]), norma(P["RightArm"] - P["LeftArm"])
    x = norma(quadril + ombro * 0.35)
    x = norma(x - up * (x * up).sum(1, keepdims=True))
    B = np.stack([x, up, np.cross(x, up)], 2)
    # vira para a frente
    d = x.mean(0) if media else x[0]
    ang = np.arctan2(d[2], d[0])
    G = rot("Y", np.array([ang]))[0]
    P = {k: v @ G.T for k, v in P.items()}
    B, RH, ombro = G @ B, G @ RH, ombro @ G.T
    e = 0.264 / (perna * 0.985)
    rumo = suave(P["Hips"], FPS * 0.7) * np.array([1, 0, 1])   # não sai do lugar: tira o passeio
    alto = chao_todo + perna * 0.985
    hip = (P["Hips"] - rumo) * e
    hip[:, 1] = (P["Hips"][:, 1] - (alto + np.median(P["Hips"][:, 1] - (P["LeftUpLeg"][:, 1] + P["RightUpLeg"][:, 1]) / 2))) * e
    pes = []
    for s, l in ((-1, "Left"), (1, "Right")):
        p = (P[l + "Foot"] - rumo) * e
        p[:, 1] = np.maximum((P[l + "Foot"][:, 1] - chao_todo) * e, 0)
        p[:, 0] = p[:, 0] * 1.0 - 0.09 * s + 0.03 * s   # quadril do chibi é mais largo
        pes.append(p)
    # cabeção e barriga não entram no chão
    pivo = np.array([0, 0.338, 0]) + hip
    cab = (pivo + np.einsum("nij,j->ni", B, [0, 0.56, 0]))[:, 1]
    tor = (pivo + np.einsum("nij,j->ni", B, [0, 0.2, 0]))[:, 1]
    sobe = np.maximum(np.maximum(0.23 - cab, 0.15 - tor), np.maximum(0.12 - pivo[:, 1], 0))
    sobe = np.maximum(sobe, suave(sobe[:, None], 1.5)[:, 0])
    if pulo:   # cabeção: pula mais alto que a pessoa enquanto os pés estão no ar
        no_ar = (np.minimum(pes[0][:, 1], pes[1][:, 1]) > 0.05).astype(float)
        sobe += pulo * suave(no_ar[:, None], 2.5)[:, 0]
    hip[:, 1] += sobe
    for p in pes:
        p[:, 1] += sobe * (p[:, 1] > 0.06)
    maos, cots = [], []
    for s, l in ((-1, "Left"), (1, "Right")):
        o, c, m = P[l + "Arm"], P[l + "ForeArm"], P[l + "Hand"]
        br = np.median(np.linalg.norm(o - c, axis=1) + np.linalg.norm(c - m, axis=1))
        h = np.einsum("nji,nj->ni", B, m - o) * 0.272 / br + np.array([0.145 * s, 0.32, 0])
        k = norma(np.einsum("nji,nj->ni", B, c - (o + m) / 2) + np.array([0.02 * s * br, -0.02 * br, 0.02 * br]))
        h[:, 0] *= s
        k[:, 0] *= s
        # a mão não atravessa a barriga nem o cabeção
        r = np.hypot(h[:, 0], h[:, 2])
        dentro = (r < 0.17) & (h[:, 1] < 0.36)
        f_ = np.where(dentro, 0.17 / np.maximum(r, 0.02), 1.0)
        h[:, 0] *= f_
        h[:, 2] *= f_
        dc = h - np.array([0, 0.58, 0])
        rc = np.linalg.norm(dc, axis=1)
        h = np.where((rc < 0.235)[:, None], np.array([0, 0.58, 0]) + dc * (0.235 / np.maximum(rc, 0.02))[:, None], h)
        maos.append(suave(h, 0.7))
        cots.append(k)
    tor = np.arcsin(np.clip(-(np.einsum("nji,nj->ni", B, ombro))[:, 2], -0.9, 0.9)) * 0.7
    rel = np.einsum("nji,njk->nik", B, RH)
    qc = quat(rel)
    qc[qc[:, 3] < 0] *= -1
    qc[:, :3] *= 0.75   # cabeça mexe um pouco menos que a da pessoa
    qc = norma(qc)
    X = np.concatenate([hip, quat(B), qc, tor[:, None], pes[0], pes[1], maos[0], maos[1], cots[0], cots[1]], 1)
    if rep == 1:   # emenda: acha começo e fim parecidos e mistura
        peso = np.array([3] * 3 + [1] * 4 + [.3] * 4 + [.5] + [4] * 12 + [.2] * 6)
        N = len(X)
        fade = int(FPS * 0.35)
        melhor = (1e9, 0, N - 1)
        for i in range(0, max(1, int(N * 0.25))):
            for j in range(int(N * 0.7), N - fade):
                y = X[j].copy()
                if y[3:7] @ X[i][3:7] < 0:
                    y[3:7] *= -1
                c = np.abs((X[i] - y) * peso).sum() + np.abs((X[i + 2] - X[i] - X[j + 2] + X[j]) * peso).sum()
                c *= 1.0 + 0.5 * (N - (j - i)) / N
                if c < melhor[0]:
                    melhor = (c, i, j)
        _, i, j = melhor
        Y = X[i:j].copy()
        for k in range(fade):   # o fim da volta segue por baixo do começo
            u = (k + 1) / (fade + 1)
            v = X[j + k].copy()
            for z in (slice(3, 7), slice(7, 11)):
                if v[z] @ Y[k][z] < 0:
                    v[z] *= -1
            Y[k] = v * (1 - u) + Y[k] * u
        X = Y
    for z in (slice(3, 7), slice(7, 11)):
        X[:, z] = norma(X[:, z])
    return X, sobe.max()


def main():
    ual = json.load(open(sys.argv[2]))
    dest = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "poker", "assets", "movimentos")
    os.makedirs(dest, exist_ok=True)
    so = sys.argv[3:]
    lido = {}
    for nome, (fonte, a, b, rep, vel, media, *pulo) in CLIPES.items():
        if so and nome not in so:
            continue
        if fonte not in lido:
            if fonte in ual:
                d = {k: np.array(v) for k, v in ual[fonte].items()}
                q = d.pop("HR")
                x, y, z, w = q.T
                R = np.moveaxis(np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)], [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
                                          [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]]), 2, 0)
                lido[fonte] = (d, R, 1 / 30)
            else:
                lido[fonte] = ler_bvh(os.path.join(sys.argv[1], fonte + ".bvh"))
        X, s = assa(*lido[fonte], a, b, rep, vel, media, *pulo)
        json.dump({"fps": FPS, "repete": rep > 0, "q": np.round(X * 1000).astype(int).ravel().tolist()}, open(os.path.join(dest, nome + ".json"), "w"), separators=(",", ":"))
        print("%-12s %5.1f s  sobe %.2f  quadril y %.2f a %.2f  pés y até %.2f" % (nome, len(X) / FPS, s, X[:, 1].min(), X[:, 1].max(), max(X[:, 13].max(), X[:, 16].max())))


main()
