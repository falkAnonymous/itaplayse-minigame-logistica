"""Confere os GLBs sem usar o Blender: medidas, base no chão, triângulos e poses.

Claude (01/01/2027): lê o arquivo que vai para o jogo, não a cena de origem.
Uso: python3 conferir_kit.py   (sai com erro se algo fugir do combinado)
"""
import json
import pathlib
import struct
import sys

PASTA = pathlib.Path(__file__).resolve().parents[3] / "jogo/assets/kit-escala"
# x, y (altura), z em metros; None = não confere
ESPERADO = {
    "caixa-pequena": (.30, .25, .30), "caixa-media": (.40, .40, .40), "caixa-grande": (.60, .40, .40),
    "caixa-avariada": (None, None, None), "palete": (1.20, .144, 1.00), "palete-avaria": (1.20, .144, 1.00),
    "mesa-conferencia": (2.40, .90, .90),
    "prateleira-inicio": (None, 3.0, None), "prateleira-continuacao": (None, 3.0, None),
    "mao-direita": (None, None, None), "mao-esquerda": (None, None, None),
}
POSES = {"aberta", "apontar", "fechar", "pegar"}
falhas = []
print(f"{'arquivo':24}{'X':>7}{'Y':>7}{'Z':>7}{'tris':>7}{'mats':>6}{'kB':>6}  extras")
for nome, alvo in ESPERADO.items():
    dados = (PASTA / f"{nome}.glb").read_bytes()
    g = json.loads(dados[20:20 + struct.unpack("<I", dados[12:16])[0]])
    acc = g["accessors"]
    visiveis = [n for n in g["nodes"] if "mesh" in n and "colonly" not in n["name"]]
    colisores = sum("colonly" in n["name"] for n in g["nodes"])
    mi, ma, tris, mats = [9e9] * 3, [-9e9] * 3, 0, set()
    for n in visiveis:
        for p in g["meshes"][n["mesh"]]["primitives"]:
            a = acc[p["attributes"]["POSITION"]]
            mi = [min(x, y) for x, y in zip(mi, a["min"])]
            ma = [max(x, y) for x, y in zip(ma, a["max"])]
            tris += acc[p["indices"]]["count"] // 3
            mats.add(p.get("material"))
    t = [b - a for a, b in zip(mi, ma)]
    extra = f"{colisores} colisores" if colisores else ""
    if nome.startswith("mao"):
        poses = {a["name"] for a in g.get("animations", [])}
        comp = -mi[2]
        extra = f"punho-ponta {comp:.3f} m, ossos {len(g['skins'][0]['joints'])}, poses {sorted(poses)}"
        if poses != POSES or abs(comp - .19) > .006:
            falhas.append(nome + ": poses ou comprimento")
    elif abs(mi[1]) > .006:
        falhas.append(f"{nome}: base em {mi[1]:.3f}")
    for eixo, a, b in zip("XYZ", alvo, t):
        if a and abs(a - b) > .012:
            falhas.append(f"{nome}: {eixo}={b:.3f}, esperado {a}")
    print(f"{nome:24}{t[0]:7.3f}{t[1]:7.3f}{t[2]:7.3f}{tris:7}{len(mats):6}{len(dados) // 1024:6}  {extra}")
print("FALHAS:" if falhas else "TUDO CERTO", *falhas, sep="\n  " if falhas else "")
sys.exit(bool(falhas))
