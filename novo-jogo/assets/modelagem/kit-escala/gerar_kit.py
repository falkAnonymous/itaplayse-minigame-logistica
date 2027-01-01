"""Kit de escala da Fase 1: caixas, palete, prateleira e mesa.

Claude (01/01/2027): 1 unidade = 1 metro; origem na base e no centro;
frente para +Z no Godot (-Y no Blender). As medidas seguem o NOVO-JOGO.md.
Uso: blender -b -P gerar_kit.py   (rode gerar_texturas.py antes)
"""
import math
import pathlib
import random

import bpy  # antes do bmesh: necessário quando o Blender roda como módulo
import bmesh
from mathutils import Matrix, Vector, noise

AQUI = pathlib.Path(__file__).resolve().parent
TEX = AQUI / "texturas"
SAIDA = AQUI.parents[2] / "jogo/assets/kit-escala"
SAIDA.mkdir(parents=True, exist_ok=True)


def limpar():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    random.seed(7)


def material(nome, cor, normal=None, rug=.8, metal=0.0, forca=1.0):
    if nome in bpy.data.materials:
        return bpy.data.materials[nome]
    m = bpy.data.materials.new(nome)
    m.use_nodes = True
    nt = m.node_tree
    p = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    p.inputs["Roughness"].default_value = rug
    p.inputs["Metallic"].default_value = metal
    if isinstance(cor, str):
        t = nt.nodes.new("ShaderNodeTexImage")
        t.image = bpy.data.images.load(str(TEX / cor), check_existing=True)
        nt.links.new(t.outputs["Color"], p.inputs["Base Color"])
    else:
        p.inputs["Base Color"].default_value = (*cor, 1)
    if normal:
        t = nt.nodes.new("ShaderNodeTexImage")
        t.image = bpy.data.images.load(str(TEX / normal), check_existing=True)
        t.image.colorspace_settings.name = "Non-Color"
        nm = nt.nodes.new("ShaderNodeNormalMap")
        nm.inputs["Strength"].default_value = forca
        nt.links.new(t.outputs["Color"], nm.inputs["Color"])
        nt.links.new(nm.outputs["Normal"], p.inputs["Normal"])
    return m


PAPELAO = lambda: material("Papelao", "papelao_cor.jpg", "papelao_normal.jpg", .88)
MADEIRA = lambda: material("Madeira", "madeira_cor.jpg", "madeira_normal.jpg", .85)
AZUL = lambda: material("MetalAzul", "metal_azul_cor.jpg", "metal_normal.jpg", .45, .1)
LARANJA = lambda: material("MetalLaranja", "metal_laranja_cor.jpg", "metal_normal.jpg", .45, .1)
CINZA = lambda: material("MetalCinza", "metal_cinza_cor.jpg", "metal_normal.jpg", .5, .25)
TAMPO = lambda: material("Tampo", "tampo_cor.jpg", None, .55)
FITA = lambda: material("Fita", (.42, .27, .12), None, .3)
BORRACHA = lambda: material("Borracha", (.03, .03, .035), None, .9)


class Peca:
    """Junta várias partes numa malha só: menos objetos para o Quest desenhar."""

    def __init__(self, nome):
        self.nome, self.bm, self.mats = nome, bmesh.new(), []
        self.uv = self.bm.loops.layers.uv.new("UVMap")

    def indice(self, m):
        if m not in self.mats:
            self.mats.append(m)
        return self.mats.index(m)

    def caixa(self, centro, tam, mat, bisel=.0, escala=.5, giro=None, suja=None):
        """Bloco com bisel; 'escala' = metros cobertos por uma repetição da textura."""
        b = bmesh.new()
        bmesh.ops.create_cube(b, size=1)
        bmesh.ops.scale(b, vec=tam, verts=b.verts)
        if bisel:
            bmesh.ops.bevel(b, geom=b.edges[:], offset=bisel, segments=1, affect="EDGES", profile=.5)
        longo = max(range(3), key=lambda i: tam[i])
        du, dv = random.random(), random.random()
        uv = b.loops.layers.uv.new("UVMap")
        for f in b.faces:
            n = max(range(3), key=lambda i: abs(f.normal[i]))
            eixos = [i for i in range(3) if i != n]
            if longo in eixos:  # veio da madeira segue o comprimento
                eixos = [longo] + [i for i in eixos if i != longo]
            for l in f.loops:
                l[uv].uv = (l.vert.co[eixos[0]] / escala + du, l.vert.co[eixos[1]] / escala + dv)
        if suja:
            suja(b)
        M = Matrix.Translation(centro) @ (giro or Matrix.Identity(4))
        b.transform(M)
        self.absorver(b, mat)

    def absorver(self, b, mat):
        i = self.indice(mat)
        for f in b.faces:
            f.material_index = i
            f.smooth = True
        me = bpy.data.meshes.new("tmp")
        b.to_mesh(me)
        b.free()
        self.bm.from_mesh(me)
        bpy.data.meshes.remove(me)

    def placa(self, centro, larg, alt, normal, mat):
        """Retângulo com a imagem inteira (etiqueta). normal: '-y', '+y'."""
        s = 1 if normal == "-y" else -1
        c = Vector(centro)
        b = bmesh.new()
        uv = b.loops.layers.uv.new("UVMap")
        vs = [b.verts.new(c + Vector((s * x * larg / 2, 0, z * alt / 2))) for x, z in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
        f = b.faces.new(vs)
        for l, t in zip(f.loops, ((0, 0), (1, 0), (1, 1), (0, 1))):
            l[uv].uv = t
        self.absorver(b, mat)

    def objeto(self):
        me = bpy.data.meshes.new(self.nome)
        self.bm.to_mesh(me)
        self.bm.free()
        for m in self.mats:
            me.materials.append(m)
        o = bpy.data.objects.new(self.nome, me)
        bpy.context.collection.objects.link(o)
        w = o.modifiers.new("Normais", "WEIGHTED_NORMAL")
        w.keep_sharp = True
        return o


def colisor(nome, centro, tam, pai):
    """Godot transforma '-convcolonly' em corpo estático invisível na importação."""
    me = bpy.data.meshes.new(nome)
    b = bmesh.new()
    bmesh.ops.create_cube(b, size=1)
    bmesh.ops.scale(b, vec=tam, verts=b.verts)
    bmesh.ops.translate(b, vec=centro, verts=b.verts)
    b.to_mesh(me)
    b.free()
    o = bpy.data.objects.new(nome + "-convcolonly", me)
    bpy.context.collection.objects.link(o)
    o.parent = pai


def exportar(arquivo):
    bpy.ops.export_scene.gltf(filepath=str(SAIDA / f"{arquivo}.glb"), export_apply=True,
                              export_yup=True, export_image_format="AUTO", export_animations=False,
                              export_tangents=False)


def caixa_papelao(arquivo, lx, ly, lz, etiqueta="arroz", avariada=False):
    limpar()
    p = Peca("Caixa")
    alt = .005  # abas e fita completam a altura total
    p.caixa((0, 0, (lz - alt) / 2), (lx, ly, lz - alt), PAPELAO(), 0 if avariada else .004, .45)
    if avariada:  # a frente recebe a textura inteira, com a mancha de vazamento
        i = p.indice(material("PapelaoMancha", "papelao_mancha_cor.jpg", "papelao_normal.jpg", .6))
        for f in p.bm.faces:
            if f.normal.y < -.9:
                f.material_index = i
                for l in f.loops:
                    l[p.uv].uv = (l.vert.co.x / lx + .5, l.vert.co.z / (lz - alt))
    # Abas de cima: a fresta no meio dá leitura de caixa de verdade
    for s in (-1, 1):
        p.caixa((0, s * (ly / 4 + .0008), lz - alt / 2 - .0006), (lx - .006, ly / 2 - .004, alt - .001), PAPELAO(), .0012, .45)
    p.caixa((0, 0, lz - .0006), (lx + .0012, .05, .0012), FITA())
    for s in (-1, 1):
        p.caixa((s * (lx / 2 + .0003), 0, lz - .036), (.001, .05, .07), FITA())
    larg = min(.24, lx * .6)
    rot = material("Etiqueta", f"etiqueta_{etiqueta}.png", None, .6)
    for lado, sy in (("-y", -1), ("+y", 1)):
        p.placa((0, sy * (ly / 2 + (.005 if avariada else .001)), lz * (.6 if avariada else .52)), larg, larg * .75, lado, rot)
    if avariada:
        amassar(p.bm, lx, ly, lz)
    p.objeto()
    exportar(arquivo)


def amassar(b, lx, ly, lz):
    """Esmaga um canto e afunda uma lateral, mantendo as quinas de papelão."""
    for e in b.edges:
        if len(e.link_faces) == 2 and e.calc_face_angle(0) > .6:
            e.smooth = False
    for _ in range(4):
        longas = [e for e in b.edges if e.calc_length() > .062]
        if not longas:
            break
        bmesh.ops.subdivide_edges(b, edges=longas, cuts=1, use_grid_fill=True)
    bmesh.ops.triangulate(b, faces=[f for f in b.faces if len(f.verts) > 4])
    n = Vector((1, -.8, 1.15)).normalized()
    limite = Vector((lx / 2, -ly / 2, lz / 2)).dot(n) - .105
    for v in b.verts:
        c = v.co - Vector((0, 0, lz / 2))
        sobra = c.dot(n) - limite
        if sobra > 0:  # canto que levou a pancada
            v.co -= n * sobra * .86
            v.co += noise.noise_vector(v.co * 26) * min(sobra, .05) * .42
        funda = max(0, 1 - math.hypot(c.y - .02, c.z + .03) / .17)
        if c.x < 0:  # lateral afundada
            v.co.x += funda ** 1.5 * .038
        v.co += noise.noise_vector(v.co * 7) * .0035 * min(1, v.co.z / .08)


def palete(arquivo="palete", avaria=False):
    limpar()
    m = material("MadeiraVermelha", "madeira_vermelha_cor.jpg", "madeira_normal.jpg", .75) if avaria else MADEIRA()
    p = Peca("Palete")
    # 1,20 x 1,00 x 0,144 m: blocos, longarinas e tábuas; entra garfo pelos 4 lados
    for x in (-.55, 0, .55):
        for y in (-.4275, 0, .4275):
            p.caixa((x, y, .022 + .039), (.10, .145, .078), m, .003, .4)
    for y in (-.4275, 0, .4275):
        p.caixa((0, y, .011), (1.2, .10, .022), m, .003, .6)
    for x in (-.55, 0, .55):
        p.caixa((x, 0, .1 + .011), (.10, 1.0, .022), m, .003, .6)
    for i in range(7):
        y = -.5 + .0575 + i * (.885 / 6)
        p.caixa((0, y, .122 + .011), (1.2, .115 if i % 3 == 0 else .095, .022), m, .003, .6,
                giro=Matrix.Rotation(math.radians(random.uniform(-.25, .25)), 4, "Z"))
    p.objeto()
    exportar(arquivo)


def prateleira(arquivo, inicio=True):
    """Módulo com vão livre de 2,70 m; passo entre módulos = 2,79 m."""
    limpar()
    p = Peca("Prateleira")
    vao, prof, alt, col = 2.70, 1.0, 3.0, .09
    xs = [vao / 2 + col / 2] + ([-vao / 2 - col / 2] if inicio else [])
    for x in xs:
        for y in (-prof / 2 + .035, prof / 2 - .035):
            p.caixa((x, y, alt / 2 + .006), (col, .07, alt), AZUL(), .005, .5)
            p.caixa((x, y, .004), (.14, .12, .008), CINZA(), 0, .5)
        for k in range(5):  # travessas e diagonais da lateral
            z = .25 + k * .6
            p.caixa((x, 0, z), (.03, prof - .14, .035), AZUL(), 0, .5)
            if k < 4:
                comp = math.hypot(prof - .14, .6)
                g = Matrix.Rotation(math.atan2(.6, prof - .14) * (1 if k % 2 else -1), 4, "X")
                p.caixa((x, 0, z + .3), (.025, comp, .03), AZUL(), 0, .5, giro=g)
        p.caixa((x, -prof / 2 - .03, .2), (.13, .05, .4), LARANJA(), .008, .5)  # protetor
    niveis = (.90, 1.80, 2.70)
    for z in niveis:
        for y in (-prof / 2 + .035, prof / 2 - .035):
            p.caixa((0, y, z - .075), (vao, .05, .11), LARANJA(), .005, .5)
        for i in range(6):  # piso em tábuas de aço, superfície útil exatamente em z
            y = -prof / 2 + .09 + i * .164
            p.caixa((0, y, z - .01), (vao, .15, .02), CINZA(), .003, .5)
    for n, z in enumerate(niveis):
        m = material(f"Endereco{n + 1}", f"endereco_{'ABC'[n]}-01.png", None, .6)
        p.placa((0, -prof / 2 + .0085, z - .075), .27, .10, "-y", m)
    o = p.objeto()
    for i, x in enumerate(xs):
        colisor(f"Col_lateral{i}", (x, 0, alt / 2), (.1, prof, alt), o)
    for i, z in enumerate(niveis):
        colisor(f"Col_nivel{i + 1}", (0, 0, z - .065), (vao, prof, .13), o)
    exportar(arquivo)


def mesa():
    limpar()
    p = Peca("Mesa")
    L, P, A = 2.4, .9, .9
    p.caixa((0, 0, A - .02), (L, P, .04), TAMPO(), .005, .6)
    p.caixa((0, -P / 2 - .003, A - .02), (L, .006, .034), BORRACHA())
    for x in (-L / 2 + .07, L / 2 - .07):
        for y in (-P / 2 + .07, P / 2 - .07):
            p.caixa((x, y, .43), (.05, .05, .84), CINZA(), .004, .5)
            p.caixa((x, y, .006), (.07, .07, .012), BORRACHA())
        p.caixa((x, 0, .82), (.04, P - .19, .05), CINZA(), .003, .5)
    for y in (-P / 2 + .07, P / 2 - .07):
        p.caixa((0, y, .82), (L - .19, .04, .05), CINZA(), .003, .5)
    p.caixa((0, 0, .24), (L - .12, P - .12, .025), CINZA(), .003, .5)
    o = p.objeto()
    colisor("Col_tampo", (0, 0, A - .03), (L, P, .06), o)
    colisor("Col_baixo", (0, 0, .24), (L - .12, P - .12, .04), o)
    for i, (x, y) in enumerate((a, b) for a in (-1.13, 1.13) for b in (-.38, .38)):
        colisor(f"Col_pe{i}", (x, y, .43), (.06, .06, .86), o)
    exportar("mesa-conferencia")


if __name__ == "__main__":
    caixa_papelao("caixa-pequena", .30, .30, .25, "cafe")
    caixa_papelao("caixa-media", .40, .40, .40, "arroz")
    caixa_papelao("caixa-grande", .60, .40, .40, "leite")
    caixa_papelao("caixa-avariada", .40, .40, .40, avariada=True)
    palete()
    palete("palete-avaria", avaria=True)
    prateleira("prateleira-inicio")
    prateleira("prateleira-continuacao", inicio=False)
    mesa()
    print("KIT OK")
