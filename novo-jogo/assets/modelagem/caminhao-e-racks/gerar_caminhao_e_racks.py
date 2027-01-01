"""Caminhão baú e prateleira cheia, no lugar dos modelos deformados.

Claude (01/01/2027): no vídeo do teste no Quest, os caminhões apareceram
amassados e as prateleiras com a textura embaralhada. Aqui cada conjunto é uma
malha única com poucos materiais, para o Quest desenhar com menos esforço.
Uso: blender -b -P gerar_caminhao_e_racks.py   (usa o kit-escala ao lado)
"""
import math
import pathlib
import sys

import bpy  # antes do bmesh: necessário quando o Blender roda como módulo
import bmesh
from mathutils import Matrix, Vector
from PIL import Image, ImageDraw, ImageFont

AQUI = pathlib.Path(__file__).resolve().parent
sys.path.insert(0, str(AQUI.parent / "kit-escala"))
import gerar_kit as kit  # noqa: E402

kit.SAIDA = AQUI.parents[2] / "jogo/assets/caminhao-e-racks"
kit.SAIDA.mkdir(parents=True, exist_ok=True)
FAIXA = AQUI / "lateral_bau.png"


def textura_lateral():
    im = Image.new("RGB", (1024, 512), (222, 226, 228))
    d = ImageDraw.Draw(im)
    for x in range(0, 1024, 64):  # chapas do baú
        d.line([(x, 0), (x, 512)], fill=(205, 210, 213), width=3)
    f = "/usr/share/fonts/truetype/liberation/LiberationSans-BoldItalic.ttf"
    d.text((512, 225), "ITAPLAYSE", font=ImageFont.truetype(f, 150), fill=(203, 98, 38), anchor="mm")
    d.text((512, 335), "LOGÍSTICA", font=ImageFont.truetype(f, 62), fill=(48, 110, 104), anchor="mm")
    for i, x in enumerate(range(0, 1024, 64)):  # faixa refletiva
        d.rectangle([x, 470, x + 63, 500], fill=(190, 40, 34) if i % 2 else (240, 240, 240))
    im.save(FAIXA, optimize=True)


def mat(nome, cor, rug=.5, metal=0.0):
    return kit.material(nome, cor, None, rug, metal)


def perfil(p, pontos, larg, m, bisel=.0):
    """Extruda um perfil lateral (y, z) na largura X: cabine com para-brisa inclinado."""
    b = bmesh.new()
    a = [b.verts.new((-larg / 2, y, z)) for y, z in pontos]
    c = [b.verts.new((larg / 2, y, z)) for y, z in pontos]
    n = len(pontos)
    b.faces.new(a)
    b.faces.new(list(reversed(c)))
    for i in range(n):
        b.faces.new((a[i], c[i], c[(i + 1) % n], a[(i + 1) % n]))
    bmesh.ops.recalc_face_normals(b, faces=b.faces[:])
    if bisel:
        bmesh.ops.bevel(b, geom=b.edges[:], offset=bisel, segments=2, affect="EDGES", profile=.6)
    b.loops.layers.uv.new("UVMap")
    p.absorver(b, m)


def quad(p, pts, m, uv=((0, 0), (1, 0), (1, 1), (0, 1))):
    b = bmesh.new()
    l = b.loops.layers.uv.new("UVMap")
    f = b.faces.new([b.verts.new(v) for v in pts])
    for lo, t in zip(f.loops, uv):
        lo[l].uv = t
    p.absorver(b, m)


def cilindro_x(p, c, r, larg, m, seg=20, bisel=.0):
    b = bmesh.new()
    bmesh.ops.create_cone(b, cap_ends=True, segments=seg, radius1=r, radius2=r, depth=larg)
    if bisel:
        bmesh.ops.bevel(b, geom=[e for e in b.edges if abs(e.verts[0].co.z - e.verts[1].co.z) < 1e-5], offset=bisel, segments=1, affect="EDGES")
    b.transform(Matrix.Translation(c) @ Matrix.Rotation(math.pi / 2, 4, "Y"))
    b.loops.layers.uv.new("UVMap")
    p.absorver(b, m)


def roda(p, c, lado):
    cilindro_x(p, c, .44, .27, mat("Pneu", (.018, .018, .02), .95), 22, .035)
    cilindro_x(p, c + Vector((lado * .122, 0, 0)), .25, .04, mat("Aro", (.55, .57, .6), .4, .6), 14, .012)
    cilindro_x(p, c + Vector((lado * .150, 0, 0)), .085, .05, mat("Aro", (.55, .57, .6), .4, .6), 10)


def caminhao(arquivo, doca=False):
    """doca=True: baú aberto atrás e rodas separadas, para a missão."""
    kit.limpar()
    p = kit.Peca("Caminhao")
    branco, pint = mat("Bau", (.78, .80, .81), .55), mat("Pintura", (.045, .17, .34), .35)
    preto, vidro = mat("Preto", (.03, .032, .036), .7), mat("Vidro", (.02, .035, .05), .12)
    cinza = mat("Aro", (.55, .57, .6), .4, .6)
    farol, lant = mat("Farol", (.95, .93, .82), .2), mat("Lanterna", (.62, .03, .025), .3)
    lateral = kit.material("Lateral", "papelao_cor.jpg", None, .6)
    no = next(n for n in lateral.node_tree.nodes if n.type == "TEX_IMAGE")
    no.image = bpy.data.images.load(str(FAIXA))
    # Frente em -Y (Godot: +Z). Baú de 4,6 m; piso a 0,92 m, acima das rodas
    yb0, yb1, zp, zt, lw = -.9, 3.7, .92, 2.72, 1.18
    p.caixa((0, (yb0 + yb1) / 2, zp - .05), (2 * lw, yb1 - yb0, .10), branco, .01)
    p.caixa((0, (yb0 + yb1) / 2, zt - .03), (2 * lw, yb1 - yb0, .06), branco, .02)
    p.caixa((0, yb0 + .03, (zp + zt) / 2), (2 * lw, .06, zt - zp), branco, .01)
    for s in (-1, 1):
        p.caixa((s * (lw - .03), (yb0 + yb1) / 2, (zp + zt) / 2), (.06, yb1 - yb0, zt - zp), branco, .01)
        x, a, b_ = s * (lw + .003), (yb0 + .06), (yb1 - .06)
        y0, y1 = (a, b_) if s > 0 else (b_, a)
        quad(p, [(x, y0, zp + .05), (x, y1, zp + .05), (x, y1, zt - .08), (x, y0, zt - .08)], lateral)
        for y in (yb0 + .03, yb1 - .03):  # cantoneiras
            p.caixa((s * lw, y, (zp + zt) / 2), (.05, .07, zt - zp + .02), cinza, .01)
    p.caixa((0, yb1 - .02, zt - .02), (2 * lw, .06, .09), cinza, .01)
    if not doca:
        for s in (-1, 1):
            p.caixa((s * .565, yb1 + .01, (zp + zt) / 2), (1.11, .05, zt - zp - .1), branco, .012)
            for dx in (.16, .34):
                p.caixa((s * dx, yb1 + .05, (zp + zt) / 2), (.03, .03, zt - zp - .2), cinza)
                p.caixa((s * dx, yb1 + .065, 1.25), (.06, .03, .12), cinza)
    # Chassi, para-choque traseiro, lanternas e proteção lateral
    for s in (-1, 1):
        p.caixa((s * .42, .75, .70), (.10, 5.7, .22), preto, .01)
        p.caixa((s * .86, yb1 - .02, .74), (.34, .06, .13), lant, .012)
        for z in (.45, .68):
            p.caixa((s * 1.10, .55, z), (.035, 1.7, .07), cinza, .008)
        p.caixa((s * .80, 1.55, .68), (.62, .04, .30), preto)  # para-barro
    p.caixa((0, yb1 - .05, .52), (2.2, .09, .12), preto, .015)
    cilindro_x(p, Vector((-.82, -.55, .47)), .21, .46, cinza, 16, .02)  # tanque
    # Cabine
    perfil(p, [(-2.93, .52), (-2.97, 1.22), (-2.90, 1.46), (-2.55, 2.24), (-2.36, 2.36), (-1.06, 2.38), (-1.04, .52)], 2.10, pint, .045)
    W = 1.05 + .004
    n = Vector((0, -.912, .41))
    a, c = Vector((0, -2.875, 1.515)), Vector((0, -2.577, 2.18))
    d = n * .010
    quad(p, [Vector((-.93, a.y, a.z)) + d, Vector((.93, a.y, a.z)) + d, Vector((.86, c.y, c.z)) + d, Vector((-.86, c.y, c.z)) + d], vidro)
    for s in (-1, 1):
        pts = [(s * W, -2.74, 1.50), (s * W, -1.62, 1.50), (s * W, -1.62, 2.16), (s * W, -2.46, 2.16)]
        quad(p, pts if s > 0 else pts[::-1], vidro)
        p.caixa((s * W, -1.55, 1.42), (.008, .014, 1.55), preto)  # vão da porta
        p.caixa((s * W, -2.62, 1.05), (.008, .014, .85), preto)
        p.caixa((s * (W + .012), -1.72, 1.32), (.025, .16, .035), cinza, .006)
        p.caixa((s * 1.24, -2.74, 1.78), (.09, .09, .44), preto, .02)  # retrovisor
        p.caixa((s * 1.13, -2.72, 1.98), (.18, .03, .03), preto)
        p.caixa((s * .76, -2.985, .86), (.36, .05, .20), farol, .02)
        p.caixa((s * .99, -2.975, .86), (.09, .05, .20), mat("Pisca", (.85, .33, .03), .3), .012)
        p.caixa((s * .98, -1.35, .55), (.22, .42, .05), preto, .01)  # degrau
        b = bmesh.new()  # arco da roda dianteira
        bmesh.ops.create_cone(b, cap_ends=True, segments=22, radius1=.49, radius2=.49, depth=.02)
        b.transform(Matrix.Translation((s * (W + .002), -2.12, .50)) @ Matrix.Rotation(math.pi / 2, 4, "Y"))
        b.loops.layers.uv.new("UVMap")
        p.absorver(b, preto)
    for i in range(4):
        p.caixa((0, -2.985, 1.03 + i * .065), (1.15, .03, .032), preto, .005)
    p.caixa((0, -3.00, .60), (2.14, .16, .24), preto, .035)
    p.caixa((0, -3.085, .62), (.42, .012, .13), branco)
    p.caixa((0, -1.75, 2.42), (1.5, .5, .09), pint, .035)
    eixos = [(-2.12, .98), (2.05, .98), (2.98, .98)]
    if not doca:
        for y, x in eixos:
            for s in (-1, 1):
                roda(p, Vector((s * x, y, .44)), s)
    p.objeto()
    if doca:
        for i, (y, x) in enumerate(eixos):
            for s in (-1, 1):
                r = kit.Peca(f"Roda{i}{'D' if s > 0 else 'E'}")
                roda(r, Vector((0, 0, 0)), s)
                r.objeto().location = (s * x, y, .44)
    kit.exportar(arquivo)


def rack_cheio():
    """Dois módulos de prateleira com caixas, numa malha só."""
    import random
    kit.limpar()
    antes = kit.exportar
    partes = []
    kit.exportar = lambda nome: None
    limpar, kit.limpar = kit.limpar, lambda: None
    try:
        def juntar(dx, dy, dz, escala=1.0):
            for o in list(bpy.context.collection.objects):
                if o in partes:
                    continue
                if "colonly" in o.name:
                    bpy.data.objects.remove(o)
                    continue
                o.matrix_world = Matrix.Translation((dx, dy, dz)) @ Matrix.Scale(escala, 4)
                partes.append(o)
        kit.prateleira("x")
        juntar(-1.395, 0, 0)
        kit.prateleira("x", inicio=False)
        juntar(1.395, 0, 0)
        random.seed(3)
        produtos = ["arroz", "leite", "feijao", "cafe", "acucar"]
        for n, z in enumerate((.0, .90, 1.80, 2.70)):
            x = -2.45
            while x < 2.35:
                tipo = random.choice([(.30, .30, .25), (.40, .40, .40), (.60, .40, .40), None])
                if tipo is None or abs(x + (tipo[0] if tipo else 0) / 2) < .32:
                    x += .28
                    continue
                kit.caixa_papelao("x", *tipo, etiqueta="arroz")
                juntar(x + tipo[0] / 2, random.uniform(-.18, .02), z + .002)
                x += tipo[0] + random.uniform(.03, .22)
    finally:
        kit.exportar, kit.limpar = antes, limpar
    for o in partes:
        for m in list(o.modifiers):
            o.modifiers.remove(m)
    bpy.ops.object.select_all(action="DESELECT")
    for o in partes:
        o.select_set(True)
    bpy.context.view_layer.objects.active = partes[0]
    bpy.ops.object.join()
    o = partes[0]
    o.name = "Rack"
    o.modifiers.new("Normais", "WEIGHTED_NORMAL").keep_sharp = True
    # Centraliza na planta: no jogo o rack é posicionado pelo centro
    xs = [v.co.x for v in o.data.vertices]
    o.data.transform(Matrix.Translation((-(min(xs) + max(xs)) / 2, 0, 0)))
    kit.exportar("rack-cheio")


if __name__ == "__main__":
    textura_lateral()
    caminhao("caminhao-bau-novo")
    caminhao("caminhao-doca", doca=True)
    rack_cheio()
    print("CAMINHAO E RACKS OK")
