"""Empilhadeira e prateleira da missão.

Claude (02/01/2027): no segundo vídeo do David, a empilhadeira apareceu com a
textura rasgada e a prateleira da missão em blocos cinza lisos.
Técnicas: chanfro com normais ponderadas, malha única com poucos materiais e
metallic 0 ou 1, como combinado com o Muse. Uso: blender -b -P <este arquivo>
"""
import math
import pathlib
import sys

import bpy  # antes do bmesh: necessário quando o Blender roda como módulo
import bmesh
from mathutils import Matrix, Vector

AQUI = pathlib.Path(__file__).resolve().parent
sys.path[:0] = [str(AQUI.parent / "kit-escala"), str(AQUI.parent / "caminhao-e-racks")]
import gerar_caminhao_e_racks as cam  # noqa: E402
kit = cam.kit
kit.SAIDA = AQUI.parents[2] / "jogo/assets/empilhadeira-e-prateleira"
kit.SAIDA.mkdir(parents=True, exist_ok=True)


def barra(p, a, c, esp, m):
    """Tubo quadrado entre dois pontos (colunas inclinadas do teto de proteção)."""
    a, c = Vector(a), Vector(c)
    d = c - a
    p.caixa((a + c) / 2, (esp, esp, d.length), m, .008, giro=d.to_track_quat("Z", "Y").to_matrix().to_4x4())


def empilhadeira():
    kit.limpar()
    p = kit.Peca("Empilhadeira")
    amar, preto = cam.mat("Amarelo", (.80, .38, .02), .4), cam.mat("Preto", (.03, .032, .036), .7)
    cinza, aco = cam.mat("Cinza", (.16, .17, .18), .6), cam.mat("Aco", (.45, .46, .48), .4, 1.0)
    verm = cam.mat("Lanterna", (.62, .03, .025), .3)
    # Frente (garfos) em -Y. Corpo, contrapeso arredondado e piso do operador
    cam.perfil(p, [(-.62, .24), (-.62, .58), (-.30, .62), (-.18, .60), (.02, .62), (.10, .98), (.86, .98), (1.02, .84), (1.05, .30), (.95, .24)], 1.04, amar, .05)
    cam.perfil(p, [(.58, .30), (.60, 1.04), (.92, 1.05), (1.12, .88), (1.15, .36), (1.08, .28)], 1.10, cinza, .07)
    p.caixa((0, -.28, .625), (.84, .52, .02), preto, .006)
    for s in (-1, 1):  # estribo e para-lamas
        p.caixa((s * .50, -.18, .36), (.14, .34, .04), preto, .01)
        p.caixa((s * .50, .82, 1.00), (.05, .05, .06), verm, .01)
    # Banco, volante e alavancas
    p.caixa((0, .33, 1.05), (.48, .46, .13), preto, .045)
    p.caixa((0, .56, 1.34), (.46, .12, .52), preto, .045, giro=Matrix.Rotation(math.radians(-10), 4, "X"))
    barra(p, (0, -.44, .62), (0, -.24, 1.14), .05, preto)
    b = bmesh.new()
    bmesh.ops.create_cone(b, cap_ends=True, segments=20, radius1=.17, radius2=.17, depth=.025)
    b.transform(Matrix.Translation((0, -.23, 1.17)) @ Matrix.Rotation(math.radians(28), 4, "X"))
    b.loops.layers.uv.new("UVMap")
    p.absorver(b, preto)
    for i in range(3):
        barra(p, (.24 + i * .06, -.42, .9), (.24 + i * .06, -.38, 1.12), .018, aco)
    p.caixa((.30, -.45, .78), (.24, .12, .28), cinza, .02)
    # Teto de proteção
    for s in (-1, 1):
        barra(p, (s * .46, -.52, .60), (s * .44, -.30, 2.12), .055, preto)
        barra(p, (s * .46, .84, 1.00), (s * .44, .62, 2.12), .055, preto)
        p.caixa((s * .44, .16, 2.14), (.06, 1.0, .05), preto, .012)
    for i in range(7):
        p.caixa((0, -.30 + i * .153, 2.15), (.86, .035, .035), preto, .008)
    cam.cilindro_x(p, Vector((.30, .55, 2.21)), .045, .07, cam.mat("Giroflex", (.9, .32, .02), .25), 12)
    # Torre, carro e garfos (palete entra a 10 cm do chão)
    for s in (-1, 1):
        p.caixa((s * .36, -.78, 1.12), (.09, .12, 2.08), cinza, .012)
        p.caixa((s * .26, -.80, 1.15), (.06, .09, 2.00), aco, .008)
        p.caixa((s * .25, -.93, .36), (.11, .045, .62), aco, .006)
        p.caixa((s * .25, -1.46, .075), (.11, 1.06, .04), aco, .006)
    cam.cilindro_x(p, Vector((0, -.80, 1.0)), .035, .10, aco, 10)
    barra(p, (0, -.80, .2), (0, -.80, 1.9), .06, aco)
    for z in (.20, 1.14, 2.14):
        p.caixa((0, -.78, z), (.80, .09, .09), cinza, .012)
    for z in (.30, .58):
        p.caixa((0, -.89, z), (.92, .04, .09), preto, .008)
    for i in range(6):  # grade de carga
        p.caixa((-.40 + i * .16, -.89, .90), (.025, .03, .62), preto, .005)
    p.caixa((0, -.89, 1.21), (.86, .035, .04), preto, .006)
    # Rodas: dianteiras maiores
    for s in (-1, 1):
        for y, r, l in ((-.42, .30, .22), (.78, .25, .18)):
            c = Vector((s * (.55 if r > .28 else .50), y, r))
            cam.cilindro_x(p, c, r, l, cam.mat("Pneu", (.018, .018, .02), .95), 22, .03)
            cam.cilindro_x(p, c + Vector((s * (l / 2 - .01), 0, 0)), r * .56, .035, amar, 14, .01)
    p.objeto()
    kit.exportar("empilhadeira-nova")


def prateleira_missao():
    """5 vãos de 0,95 m, um por produto. Os pisos ficam logo abaixo de onde
    o jogo encaixa as caixas: 0,49 m, 1,16 m e 1,83 m."""
    kit.limpar()
    p = kit.Peca("Prateleira")
    L, prof, alt = 4.75, .62, 2.35
    for i in range(6):
        x = -L / 2 + i * .95
        for y in (-prof / 2 + .02, prof / 2 - .02):
            p.caixa((x, y, alt / 2), (.045, .045, alt), kit.AZUL(), .005)
            p.caixa((x, y, .005), (.09, .09, .01), kit.CINZA())
        for z in (.2, .82, 1.49, 2.2):
            p.caixa((x, 0, z), (.025, prof - .06, .03), kit.AZUL())
    for z in (.49, 1.16, 1.83):
        p.caixa((0, 0, z - .012), (L, prof - .02, .024), kit.CINZA(), .003)
        for y in (-prof / 2, prof / 2):
            p.caixa((0, y, z - .035), (L + .05, .03, .07), kit.LARANJA(), .005)
    for s in (-1, 1):  # travamento em X no fundo
        g = Matrix.Rotation(s * math.atan2(1.9, L), 4, "Y")
        p.caixa((0, prof / 2 - .005, 1.2), (math.hypot(L, 1.9), .006, .03), kit.CINZA(), giro=g)
    p.objeto()
    kit.exportar("prateleira-missao")


if __name__ == "__main__":
    empilhadeira()
    prateleira_missao()
    print("MODELOS OK")
