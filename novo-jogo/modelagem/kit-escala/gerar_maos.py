"""Mãos com luva de trabalho, em tamanho natural, com esqueleto e poses.

Claude (01/01/2027): refeitas do zero porque a mão do jogo atual parecia
grande e virada. Comprimento do punho à ponta do dedo médio: 0,19 m.
Origem no punho; dedos para -Z e palma para -Y no Godot.
Uso: blender -b -P gerar_maos.py
"""
import math
import pathlib

import bpy  # antes do bmesh: necessário quando o Blender roda como módulo
import bmesh
from mathutils import Matrix, Quaternion, Vector

AQUI = pathlib.Path(__file__).resolve().parent
SAIDA = AQUI.parents[1] / "projeto/assets/kit-escala"
TAM = 1024

# nome: (base x, y, z), ângulo de abertura, comprimentos das 3 falanges, raio
DEDOS = {
    "indicador": ((-.0315, .094, .000), -5.5, (.040, .0245, .0185), .0098),
    "medio": ((-.0100, .098, .002), -1.0, (.0435, .0270, .0190), .0100),
    "anelar": ((.0120, .0945, .001), 4.0, (.0405, .0255, .0185), .0096),
    "minimo": ((.0325, .086, -.002), 10.0, (.0315, .0195, .0170), .0086),
}
POLEGAR = ((-.020, .022, -.008), (-.0445, .0520, -.0150), (-.0600, .0800, -.0180), (-.0690, .1060, -.0190))

# Flexão de cada falange em graus (base, meio, ponta); polegar idem
POSES = {
    "aberta": {"indicador": (8, 12, 8), "medio": (10, 14, 9), "anelar": (13, 16, 10), "minimo": (16, 18, 11), "polegar": (4, 6, 6)},
    "pegar": {"indicador": (38, 42, 24), "medio": (42, 44, 25), "anelar": (45, 45, 26), "minimo": (47, 45, 26), "polegar": (16, 20, 18)},
    "fechar": {"indicador": (64, 80, 44), "medio": (67, 82, 45), "anelar": (69, 82, 45), "minimo": (70, 80, 44), "polegar": (24, 30, 32)},
    "apontar": {"indicador": (3, 4, 3), "medio": (67, 82, 45), "anelar": (69, 82, 45), "minimo": (70, 80, 44), "polegar": (22, 28, 30)},
}


def juntas(s):
    """Posições das articulações; s = 1 direita, -1 esquerda (espelhada)."""
    r = {}
    for nome, (base, ang, comps, raio) in DEDOS.items():
        p = Vector(base)
        d = Vector((math.sin(math.radians(ang)), math.cos(math.radians(ang)), -.04)).normalized()
        pts = [p.copy()]
        for c in comps:
            p = p + d * c
            pts.append(p.copy())
        r[nome] = ([Vector((v.x * s, v.y, v.z)) for v in pts], raio)
    r["polegar"] = ([Vector((v[0] * s, v[1], v[2])) for v in POLEGAR], .0125)
    return r


def capsula(b, p0, p1, r0, r1, n=9):
    for i in range(n + 1):
        t = i / n
        bmesh.ops.create_icosphere(b, subdivisions=3, radius=r0 + (r1 - r0) * t, matrix=Matrix.Translation(p0.lerp(p1, t)))


def elipsoide(b, c, r, giro=0):
    M = Matrix.Translation(c) @ Matrix.Rotation(giro, 4, "Z") @ Matrix.Diagonal((*r, 1))
    bmesh.ops.create_icosphere(b, subdivisions=4, radius=1, matrix=M)


def mod(o, tipo, **k):
    m = o.modifiers.new(tipo, tipo)
    for a, v in k.items():
        setattr(m, a, v)
    return m


def aplicar(o):
    dg = bpy.context.evaluated_depsgraph_get()
    me = bpy.data.meshes.new_from_object(o.evaluated_get(dg))
    o.modifiers.clear()
    me.validate()
    o.data = me


def objeto(nome, b):
    me = bpy.data.meshes.new(nome)
    b.to_mesh(me)
    b.free()
    o = bpy.data.objects.new(nome, me)
    bpy.context.collection.objects.link(o)
    return o


def corpo(s, J):
    b = bmesh.new()
    for nome, (pts, r) in J.items():
        if nome == "polegar":
            capsula(b, pts[0], pts[1], .0155, .0130)
            capsula(b, pts[1], pts[2], .0128, .0112)
            capsula(b, pts[2], pts[3] - (pts[3] - pts[2]).normalized() * .009, .0114, .0090)
            continue
        raios = (r * 1.10, r * 1.03, r * .97, r * .84)
        for i in range(3):
            fim = pts[i + 1] if i < 2 else pts[3] - (pts[3] - pts[2]).normalized() * raios[3]
            capsula(b, pts[i], fim, raios[i], raios[i + 1])
        # Metacarpo: do punho ao nó do dedo, forma o dorso
        capsula(b, Vector((pts[0].x * .58, .006, .001)), pts[0], .0150, r * 1.24, 12)
    elipsoide(b, Vector((0, .050, -.005)), (.040, .050, .0135))
    elipsoide(b, Vector((-.026 * s, .036, -.012)), (.0165, .030, .0135), .45 * s)  # base do polegar
    elipsoide(b, Vector((.027 * s, .034, -.010)), (.0145, .032, .0125))  # lado do mínimo
    elipsoide(b, Vector((0, -.004, -.001)), (.029, .026, .0205))  # punho
    o = objeto("alta", b)
    mod(o, "REMESH", mode="VOXEL", voxel_size=.0013)
    mod(o, "SMOOTH", factor=.5, iterations=7)
    aplicar(o)
    return o


def punho():
    """Canhão de malha com faixa refletiva; aberto atrás, com forro."""
    b = bmesh.new()
    perfil = [(.0325, .0245, .010), (.0335, .0255, .004), (.0320, .0240, -.010), (.0325, .0245, -.030), (.0340, .0260, -.055),
              (.0350, .0268, -.068), (.0338, .0256, -.070), (.0315, .0235, -.062)]
    n, aneis = 28, []
    for rx, rz, y in perfil:
        aneis.append([b.verts.new((math.cos(i / n * math.tau) * rx, y, math.sin(i / n * math.tau) * rz - .001)) for i in range(n)])
    for a, c in zip(aneis, aneis[1:]):
        for i in range(n):
            b.faces.new((a[i], a[(i + 1) % n], c[(i + 1) % n], c[i]))
    b.faces.new(aneis[-1])
    bmesh.ops.recalc_face_normals(b, faces=b.faces[:])
    return objeto("punho", b)


def no_mat(nt, tipo, **v):
    n = nt.nodes.new(tipo)
    for k, x in v.items():
        setattr(n, k, x)
    return n


def material_alto():
    """Cor por posição: palma emborrachada, dorso de malha, faixa refletiva."""
    m = bpy.data.materials.new("alto")
    m.use_nodes = True
    nt = m.node_tree
    nt.nodes.clear()
    L = nt.links.new
    geo, sep, sepn = no_mat(nt, "ShaderNodeNewGeometry"), no_mat(nt, "ShaderNodeSeparateXYZ"), no_mat(nt, "ShaderNodeSeparateXYZ")
    L(geo.outputs["Position"], sep.inputs[0])
    L(geo.outputs["Normal"], sepn.inputs[0])

    def conta(op, a, c=None, d=None):
        n = no_mat(nt, "ShaderNodeMath", operation=op)
        for i, x in enumerate((a, c, d)):
            if x is None:
                continue
            if isinstance(x, (int, float)):
                n.inputs[i].default_value = x
            else:
                L(x, n.inputs[i])
        return n.outputs[0]

    def faixa(v, a, c):
        n = no_mat(nt, "ShaderNodeMapRange", interpolation_type="SMOOTHSTEP")
        L(v, n.inputs["Value"])
        n.inputs["From Min"].default_value, n.inputs["From Max"].default_value = a, c
        return n.outputs["Result"]

    def ruido(esc, det=3):
        n = no_mat(nt, "ShaderNodeTexNoise")
        n.inputs["Scale"].default_value, n.inputs["Detail"].default_value = esc, det
        L(geo.outputs["Position"], n.inputs["Vector"])
        return n.outputs[0]

    def mistura(f, a, c):
        n = no_mat(nt, "ShaderNodeMix", data_type="RGBA")
        L(f, n.inputs[0])
        for i, x in ((6, a), (7, c)):
            if isinstance(x, tuple):
                n.inputs[i].default_value = (*x, 1)
            else:
                L(x, n.inputs[i])
        return n.outputs[2]

    borda = conta("MULTIPLY_ADD", ruido(60), .25, -.125)
    palma = faixa(conta("ADD", conta("MULTIPLY", sepn.outputs[2], -1), borda), -.12, .02)
    palma = conta("MULTIPLY", palma, faixa(sep.outputs[1], .006, .010))
    # Malha tricotada: cruzamento de ondas finas
    trama = conta("MULTIPLY", conta("SINE", conta("MULTIPLY", sep.outputs[0], 3400)), conta("SINE", conta("MULTIPLY", sep.outputs[1], 3400)))
    malha = mistura(conta("MULTIPLY_ADD", trama, .5, .5), (.030, .060, .085), (.075, .125, .160))
    borr = mistura(ruido(420, 4), (.012, .013, .015), (.050, .052, .056))
    cor = mistura(palma, malha, borr)
    y = sep.outputs[1]
    refl = conta("MULTIPLY", faixa(y, -.044, -.0435), conta("SUBTRACT", 1, faixa(y, -.0245, -.024)))
    cor = mistura(refl, cor, (.62, .47, .05))
    prata = conta("MULTIPLY", faixa(y, -.038, -.0375), conta("SUBTRACT", 1, faixa(y, -.0305, -.030)))
    cor = mistura(prata, cor, (.62, .64, .66))
    ao = no_mat(nt, "ShaderNodeAmbientOcclusion", samples=12)
    ao.inputs["Distance"].default_value = .012
    sombra = conta("MULTIPLY_ADD", ao.outputs["AO"], .6, .4)
    final = no_mat(nt, "ShaderNodeMix", data_type="RGBA", blend_type="MULTIPLY")
    final.inputs[0].default_value = 1
    L(cor, final.inputs[6])
    comb = no_mat(nt, "ShaderNodeCombineColor")
    for i in range(3):
        L(sombra, comb.inputs[i])
    L(comb.outputs[0], final.inputs[7])
    em, out = no_mat(nt, "ShaderNodeEmission"), no_mat(nt, "ShaderNodeOutputMaterial")
    L(final.outputs[2], em.inputs[0])
    L(em.outputs[0], out.inputs["Surface"])
    # Relevo (usado só no bake da normal)
    alt = conta("ADD", conta("MULTIPLY", trama, conta("SUBTRACT", 1, palma)), conta("MULTIPLY", ruido(420, 4), conta("MULTIPLY", palma, 1.6)))
    bump, dif = no_mat(nt, "ShaderNodeBump"), no_mat(nt, "ShaderNodeBsdfDiffuse")
    bump.inputs["Strength"].default_value = .55
    bump.inputs["Distance"].default_value = .0006
    L(alt, bump.inputs["Height"])
    L(bump.outputs["Normal"], dif.inputs["Normal"])
    return m, em, dif, out


def escolher(*objs):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[-1]


def esqueleto(s, J):
    a = bpy.data.objects.new("Esqueleto", bpy.data.armatures.new("Esqueleto"))
    bpy.context.collection.objects.link(a)
    escolher(a)
    bpy.ops.object.mode_set(mode="EDIT")
    eb = a.data.edit_bones
    p = eb.new("punho")
    p.head, p.tail = (0, -.02, 0), (0, .05, 0)
    p.align_roll(Vector((0, 0, 1)))
    for nome, (pts, _) in J.items():
        pai = p
        for i in range(3):
            o = eb.new(f"{nome}_{i + 1}")
            o.head, o.tail = pts[i], pts[i + 1]
            # Z do osso aponta para o dorso: girar em -X sempre fecha o dedo
            o.align_roll(Vector((-.62 * s, .1, .72)) if nome == "polegar" else Vector((0, 0, 1)))
            o.parent, o.use_connect = pai, i > 0
            pai = o
    bpy.ops.object.mode_set(mode="OBJECT")
    return a


def degrau(x, a, b):
    t = max(0.0, min(1.0, (x - a) / (b - a)))
    return t * t * (3 - 2 * t)


def dedo_proximo(co, J):
    """Dedo mais perto do ponto: (nome, distância ao longo dele, distância do eixo)."""
    melhor = None
    for nome, (pts, raio) in J.items():
        acum = 0.0
        for i in range(3):
            d = pts[i + 1] - pts[i]
            t = (co - pts[i]).dot(d) / d.length_squared
            t = max(-1.0 if i == 0 else 0.0, min(1.0, t))
            dist = (co - (pts[i] + d * t)).length
            if melhor is None or dist / raio < melhor[0]:
                melhor = (dist / raio, nome, acum + d.length * t, dist)
            acum += d.length
    return melhor[1:]


def cortar_juntas(o, J):
    """Anéis de corte nas juntas: sem eles a malha rasga com a mão fechada."""
    b = bmesh.new()
    b.from_mesh(o.data)
    for nome, (pts, _) in J.items():
        l1 = (pts[1] - pts[0]).length
        for i, desl in ((1, (-.009, -.0055, -.002, .002, .0055, .009)), (2, (-.007, -.003, .001, .005))):
            d = ((pts[i] - pts[i - 1]).normalized() + (pts[i + 1] - pts[i]).normalized()).normalized()
            for x in desl:
                centro = pts[i] + d * x
                fs = []
                for f in b.faces:
                    c = f.calc_center_median()
                    q = dedo_proximo(c, J)
                    if q[0] == nome and q[1] > l1 * .45 and (c - centro).length < .03:
                        fs.append(f)
                g = set(fs) | {e for f in fs for e in f.edges} | {v for f in fs for v in f.verts}
                bmesh.ops.bisect_plane(b, geom=list(g), dist=.0006, plane_co=centro, plane_no=d)
    bmesh.ops.triangulate(b, faces=b.faces[:], quad_method="BEAUTY")
    b.to_mesh(o.data)
    b.free()
    o.data.validate()


def pesos(o, J):
    """Pesos calculados pela distância ao longo do dedo.

    O peso automático do Blender rasgava a malha com a mão fechada; aqui a
    passagem entre falanges é sempre suave e cada vértice usa até 4 ossos.
    """
    for g in o.vertex_groups:
        g.remove(range(len(o.data.vertices)))
    for v in o.data.vertices:
        nome, ao_longo, dist = dedo_proximo(v.co, J)
        pts = J[nome][0]
        l1 = (pts[1] - pts[0]).length
        l2 = l1 + (pts[2] - pts[1]).length
        if nome == "polegar":
            k0 = degrau(ao_longo, .002, .034) * (1 - degrau(dist, .0155, .024))
        else:
            k0 = degrau(ao_longo, -.006, .013)
        if v.co.y < .012:
            k0 = 0.0  # punho rígido
        k1, k2 = degrau(ao_longo, l1 - .008, l1 + .008), degrau(ao_longo, l2 - .007, l2 + .007)
        for osso, w in (("punho", 1 - k0), (f"{nome}_1", k0 * (1 - k1)), (f"{nome}_2", k0 * k1 * (1 - k2)), (f"{nome}_3", k0 * k1 * k2)):
            if w > .001:
                o.vertex_groups[osso].add([v.index], w, "REPLACE")


def animar(a):
    sc = bpy.context.scene
    sc.render.fps = 30
    for pb in a.pose.bones:
        pb.rotation_mode = "QUATERNION"

    def por(pose, quadro):
        for dedo, angs in POSES[pose].items():
            for i, g in enumerate(angs):
                pb = a.pose.bones[f"{dedo}_{i + 1}"]
                pb.rotation_quaternion = Quaternion((1, 0, 0), math.radians(-g))
                pb.keyframe_insert("rotation_quaternion", frame=quadro)

    a.animation_data_create()
    for pose in POSES:
        ac = bpy.data.actions.new(pose)
        a.animation_data.action = ac
        por("aberta", 1)
        por(pose, 6)
        a.animation_data.action = None
        t = a.animation_data.nla_tracks.new()
        t.name = pose
        t.strips.new(pose, 1, ac).name = pose
        t.mute = True
    for pb in a.pose.bones:
        pb.rotation_quaternion = Quaternion()


def mao(lado, s):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    J = juntas(s)
    alta, pu = corpo(s, J), punho()
    baixa = alta.copy()
    baixa.data = alta.data.copy()
    bpy.context.collection.objects.link(baixa)
    mod(baixa, "DECIMATE", ratio=min(1, 2000 / sum(len(f.vertices) - 2 for f in baixa.data.polygons)))
    aplicar(baixa)
    cortar_juntas(baixa, J)
    pub = pu.copy()
    pub.data = pu.data.copy()
    bpy.context.collection.objects.link(pub)
    escolher(pub, baixa)
    bpy.ops.object.join()
    baixa.name = "Mao"
    for o in (alta, pu, baixa):
        for f in o.data.polygons:
            f.use_smooth = True
    escolher(baixa)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(62), island_margin=.006)
    bpy.ops.object.mode_set(mode="OBJECT")

    m, em, dif, out = material_alto()
    for o in (alta, pu):
        o.data.materials.clear()
        o.data.materials.append(m)
    luva = bpy.data.materials.new("Luva")
    luva.use_nodes = True
    nt = luva.node_tree
    pr = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    pr.inputs["Roughness"].default_value = .72
    icor, inor = bpy.data.images.new(f"luva_{lado}_cor", TAM, TAM), bpy.data.images.new(f"luva_{lado}_normal", TAM, TAM)
    inor.colorspace_settings.name = "Non-Color"
    tc, tn = no_mat(nt, "ShaderNodeTexImage", image=icor), no_mat(nt, "ShaderNodeTexImage", image=inor)
    baixa.data.materials.clear()
    baixa.data.materials.append(luva)
    sc.render.bake.use_selected_to_active = True
    sc.render.bake.cage_extrusion = .003
    sc.render.bake.max_ray_distance = .007
    sc.render.bake.margin = 6
    escolher(alta, pu, baixa)
    for tipo, no, am in (("EMIT", tc, 8), ("NORMAL", tn, 2)):
        nt.nodes.active = no
        m.node_tree.links.new((em if tipo == "EMIT" else dif).outputs[0], out.inputs["Surface"])
        sc.cycles.samples = am
        bpy.ops.object.bake(type=tipo)
    nt.links.new(tc.outputs[0], pr.inputs["Base Color"])
    nm = no_mat(nt, "ShaderNodeNormalMap")
    nt.links.new(tn.outputs[0], nm.inputs["Color"])
    nt.links.new(nm.outputs[0], pr.inputs["Normal"])
    for o in (alta, pu):
        bpy.data.objects.remove(o)

    arm = esqueleto(s, J)
    escolher(baixa, arm)
    bpy.ops.object.parent_set(type="ARMATURE_NAME")
    pesos(baixa, J)
    baixa.data.validate()
    soltos = sum(1 for v in baixa.data.vertices if not v.groups)
    animar(arm)
    bpy.ops.export_scene.gltf(filepath=str(SAIDA / f"mao-{lado}.glb"), export_yup=True, export_image_format="JPEG",
                              export_jpeg_quality=88, export_animation_mode="NLA_TRACKS", export_influence_nb=4,
                              export_anim_slide_to_zero=True)
    print("MAO OK", lado, "tris", sum(len(f.vertices) - 2 for f in baixa.data.polygons), "sem peso", soltos)


if __name__ == "__main__":
    mao("direita", 1)
    mao("esquerda", -1)
