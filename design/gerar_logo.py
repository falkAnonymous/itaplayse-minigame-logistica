#!/usr/bin/env python3
"""Logo oficial original do Itaplayse Minigame Logística (arte 100% própria, Pillow).

Conceito: caixa isométrica aberta sobre palete, com botão "play" no centro
(o PLAY de ItaPLAYse), seta circular de fluxo logístico em volta, selo de
conferência OK e tipografia pesada inclinada com extrusão/contorno.
Paleta do jogo: azul-marinho, teal e âmbar.

Saídas:
  jogo/texturas/logo.png   2048x1024 transparente (menu/abertura)
  design/logo-itaplayse.png 2400x1350 fundo escuro (entrega/apresentação)
  jogo/icon.png            1024x1024 ícone do app
"""
import math
import os

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

S = 2  # supersampling
BASE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FONTS = "/usr/share/fonts/truetype/noto"
F_COND_BLACK_I = f"{FONTS}/NotoSansDisplay-CondensedBlackItalic.ttf"
F_BLACK_I = f"{FONTS}/NotoSansDisplay-BlackItalic.ttf"
F_EXTRA_BOLD = f"{FONTS}/NotoSans-ExtraBold.ttf"

NAVY_DARK = (4, 18, 36, 255)
NAVY = (8, 38, 68, 255)
TEAL = (23, 190, 187, 255)
CYAN = (53, 196, 255, 255)
AMBER = (255, 183, 3, 255)
ORANGE = (240, 127, 19, 255)
WHITE = (255, 255, 255, 255)


def sc(v):
    return v * S


def pts(points):
    return [(sc(x), sc(y)) for x, y in points]


def font(path, size):
    return ImageFont.truetype(path, int(sc(size)))


def gradient(size, stops, direction="h"):
    """stops: [(pos0..1, (r,g,b)), ...] -> imagem RGBA opaca."""
    w, h = size
    if direction == "h":
        t = np.linspace(0, 1, w)[None, :].repeat(h, axis=0)
    elif direction == "v":
        t = np.linspace(0, 1, h)[:, None].repeat(w, axis=1)
    else:  # diagonal
        yy, xx = np.mgrid[0:h, 0:w]
        t = (xx / max(w - 1, 1) * 0.65 + yy / max(h - 1, 1) * 0.35)
    pos = np.array([p for p, _ in stops], dtype=float)
    cols = np.array([c[:3] for _, c in stops], dtype=float)
    out = np.zeros((h, w, 4), dtype=np.uint8)
    for ch in range(3):
        out[:, :, ch] = np.interp(t, pos, cols[:, ch]).astype(np.uint8)
    out[:, :, 3] = 255
    return Image.fromarray(out, "RGBA")


def radial_glow(size, center, radius, color, max_alpha):
    w, h = size
    yy, xx = np.mgrid[0:h, 0:w]
    d = np.sqrt((xx - center[0]) ** 2 + (yy - center[1]) ** 2) / radius
    a = np.clip(1 - d, 0, 1) ** 2 * max_alpha
    out = np.zeros((h, w, 4), dtype=np.uint8)
    out[:, :, 0], out[:, :, 1], out[:, :, 2] = color[:3]
    out[:, :, 3] = a.astype(np.uint8)
    return Image.fromarray(out, "RGBA")


def poly_gradient(base, points, stops, direction="v", outline=None, width=0):
    """Preenche polígono (coords finais) com gradiente + contorno opcional."""
    p = pts(points)
    xs = [q[0] for q in p]
    ys = [q[1] for q in p]
    x0, y0, x1, y1 = int(min(xs)), int(min(ys)), int(max(xs)), int(max(ys))
    mask = Image.new("L", base.size, 0)
    ImageDraw.Draw(mask).polygon(p, fill=255)
    grad = gradient((max(x1 - x0, 1), max(y1 - y0, 1)), stops, direction)
    layer = Image.new("RGBA", base.size, (0, 0, 0, 0))
    layer.paste(grad, (x0, y0))
    layer.putalpha(mask)
    base.alpha_composite(layer)
    if outline and width:
        d = ImageDraw.Draw(base)
        d.line(p + [p[0]], fill=outline, width=int(sc(width)), joint="curve")


def text_width(text, fnt, tracking=0):
    d = ImageDraw.Draw(Image.new("RGBA", (8, 8)))
    return (sum(d.textlength(c, font=fnt) for c in text)
            + sc(tracking) * max(len(text) - 1, 0)) / S


def fit_font(path, text, target_w, tracking=0, start=400):
    size = start
    while size > 10 and text_width(text, font(path, size), tracking) > target_w:
        size -= 2
    return font(path, size), size


def text_mask(canvas_size, xy, text, fnt, stroke=0, tracking=0):
    mask = Image.new("L", canvas_size, 0)
    d = ImageDraw.Draw(mask)
    x, y = sc(xy[0]), sc(xy[1])
    if tracking:
        for c in text:
            d.text((x, y), c, font=fnt, fill=255,
                   stroke_width=int(sc(stroke)))
            x += d.textlength(c, font=fnt) + sc(tracking)
    else:
        d.text((x, y), text, font=fnt, fill=255, stroke_width=int(sc(stroke)))
    return mask


def paste_color(base, mask, color, offset=(0, 0)):
    layer = Image.new("RGBA", base.size, color)
    layer.putalpha(mask)
    if offset != (0, 0):
        shifted = Image.new("RGBA", base.size, (0, 0, 0, 0))
        shifted.alpha_composite(layer, (int(sc(offset[0])), int(sc(offset[1]))))
        layer = shifted
    base.alpha_composite(layer)


def paste_gradient_mask(base, mask, stops, direction="v"):
    bbox = mask.getbbox()
    if not bbox:
        return
    grad = gradient((bbox[2] - bbox[0], bbox[3] - bbox[1]), stops, direction)
    layer = Image.new("RGBA", base.size, (0, 0, 0, 0))
    layer.paste(grad, (bbox[0], bbox[1]))
    layer.putalpha(mask)
    base.alpha_composite(layer)


def draw_word(base, xy, segments, fnt, extrusion=16):
    """Palavra pesada: sombra, extrusão marinho, contorno branco + marinho,
    preenchimento em gradiente por segmento e brilho diagonal."""
    full = "".join(t for t, _ in segments)
    # sombra suave
    shadow_mask = text_mask(base.size, xy, full, fnt, stroke=22)
    shadow = Image.new("RGBA", base.size, (0, 0, 0, 170))
    shadow.putalpha(shadow_mask.filter(ImageFilter.GaussianBlur(sc(10))))
    shifted = Image.new("RGBA", base.size, (0, 0, 0, 0))
    shifted.alpha_composite(shadow, (int(sc(14)), int(sc(22))))
    base.alpha_composite(shifted)
    # extrusão 3D (camadas deslocadas)
    sil = text_mask(base.size, xy, full, fnt, stroke=13)
    for i in range(extrusion, 0, -2):
        paste_color(base, sil, (5, 24, 48, 255), offset=(i * 0.75, i))
    # contorno branco (adesivo) e marinho
    paste_color(base, text_mask(base.size, xy, full, fnt, stroke=21), WHITE)
    paste_color(base, sil, NAVY_DARK)
    # preenchimento por segmento
    d = ImageDraw.Draw(Image.new("RGBA", (8, 8)))
    x = xy[0]
    for text, stops in segments:
        m = text_mask(base.size, (x, xy[1]), text, fnt)
        paste_gradient_mask(base, m, stops, direction="v")
        x += d.textlength(text, font=fnt) / S
    # brilho diagonal na metade superior
    gloss_mask = text_mask(base.size, xy, full, fnt)
    bbox = gloss_mask.getbbox()
    band = Image.new("L", base.size, 0)
    bd = ImageDraw.Draw(band)
    bx0, by0, bx1, by1 = bbox
    bd.polygon([(bx0, by0), (bx0 + (bx1 - bx0) * 0.55, by0),
                (bx0 + (bx1 - bx0) * 0.30, by0 + (by1 - by0) * 0.52),
                (bx0, by0 + (by1 - by0) * 0.52)], fill=90)
    gloss = Image.new("RGBA", base.size, (255, 255, 255, 0))
    gloss.putalpha(np.minimum(np.array(gloss_mask), np.array(band)).astype(np.uint8)
                   if False else Image.fromarray(
                       np.minimum(np.array(gloss_mask),
                                  np.array(band)).astype(np.uint8)))
    base.alpha_composite(gloss)
    return x - xy[0]


def sparkle(base, cx, cy, r, color):
    p = [(cx, cy - r), (cx + r * 0.22, cy - r * 0.22), (cx + r, cy),
         (cx + r * 0.22, cy + r * 0.22), (cx, cy + r),
         (cx - r * 0.22, cy + r * 0.22), (cx - r, cy),
         (cx - r * 0.22, cy - r * 0.22)]
    ImageDraw.Draw(base).polygon(pts(p), fill=color)


def draw_emblem(base, cx, cy, k=1.0, speed_lines=True):
    """Selo hexagonal com caixa+play. k = escala (1 = logo horizontal)."""
    def T(points):
        return [(cx + x * k, cy + y * k) for x, y in points]

    d = ImageDraw.Draw(base)
    if speed_lines:
        for i, (yy, ln, col) in enumerate([(-150, 92, TEAL), (-40, 112, AMBER),
                                           (70, 100, CYAN), (175, 80, TEAL)]):
            x1 = cx - 332 * k
            x0 = x1 - ln * k
            y = cy + yy * k
            d.rounded_rectangle(
                [sc(x0), sc(y - 17 * k), sc(x1), sc(y + 17 * k)],
                radius=sc(17 * k), fill=col[:3] + (235,))

    # sombra do selo
    hex_pts = [(0, -405), (350, -203), (350, 203), (0, 405),
               (-350, 203), (-350, -203)]
    shadow = Image.new("RGBA", base.size, (0, 0, 0, 0))
    ImageDraw.Draw(shadow).polygon(
        pts([(x + 16, y + 26) for x, y in T(hex_pts)]), fill=(0, 0, 0, 165))
    base.alpha_composite(shadow.filter(ImageFilter.GaussianBlur(sc(14 * k))))

    # corpo do selo
    poly_gradient(base, T(hex_pts),
                  [(0, (16, 74, 110)), (0.45, (9, 44, 76)), (1, (5, 22, 44))],
                  direction="d")
    d = ImageDraw.Draw(base)
    d.line(pts(T(hex_pts) + [T(hex_pts)[0]]), fill=TEAL,
           width=int(sc(20 * k)), joint="curve")
    inner = [(x * 0.925, y * 0.935) for x, y in hex_pts]
    d.line(pts(T(inner) + [T(inner)[0]]), fill=AMBER,
           width=int(sc(5 * k)), joint="curve")

    # textura interna: faixas diagonais discretas + pontos
    clip = Image.new("L", base.size, 0)
    ImageDraw.Draw(clip).polygon(pts(T(inner)), fill=255)
    deco = Image.new("RGBA", base.size, (0, 0, 0, 0))
    dd = ImageDraw.Draw(deco)
    for i in range(-6, 7):
        x = cx + i * 95 * k
        dd.line([(sc(x), sc(cy - 430 * k)), (sc(x - 260 * k), sc(cy + 430 * k))],
                fill=(53, 196, 255, 26), width=int(sc(26 * k)))
    for gx in range(-3, 4):
        for gy in range(-4, 5):
            px, py = cx + gx * 92 * k, cy + gy * 92 * k
            dd.ellipse([sc(px - 5 * k), sc(py - 5 * k),
                        sc(px + 5 * k), sc(py + 5 * k)], fill=(255, 255, 255, 30))
    deco.putalpha(Image.fromarray(
        np.minimum(np.array(deco.split()[3]), np.array(clip)).astype(np.uint8)))
    base.alpha_composite(deco)
    base.alpha_composite(radial_glow(base.size, (sc(cx), sc(cy - 60 * k)),
                                     sc(430 * k), (23, 190, 187), 70))

    d = ImageDraw.Draw(base)
    # seta circular de fluxo (atrás da caixa), teal -> âmbar
    bbox = [sc(cx - 320 * k), sc(cy - 340 * k), sc(cx + 320 * k), sc(cy + 300 * k)]
    d.arc(bbox, start=122, end=342, fill=NAVY_DARK, width=int(sc(52 * k)))
    steps = 26
    for i in range(steps):
        a0 = 122 + (342 - 122) * i / steps
        a1 = 122 + (342 - 122) * (i + 1) / steps + 1.5
        t = i / (steps - 1)
        col = tuple(int(TEAL[c] + (AMBER[c] - TEAL[c]) * t) for c in range(3)) + (255,)
        d.arc(bbox, start=a0, end=a1, fill=col, width=int(sc(36 * k)))
    # ponta da seta: guardada p/ desenhar por cima da caixa (fluxo chegando)
    ang = math.radians(342)
    ex, ey = cx + 320 * k * math.cos(ang), cy - 20 * k + 320 * k * math.sin(ang)
    arrow_tip = (ex + 16 * k, ey + 88 * k)
    arrow_back1 = (ex - 58 * k, ey - 6 * k)
    arrow_back2 = (ex + 52 * k, ey - 34 * k)

    # palete
    for i, yy in enumerate([252, 292]):
        poly_gradient(base, T([(-252, yy), (252, yy), (218, yy + 30), (-218, yy + 30)]),
                      [(0, (196, 138, 76)), (1, (138, 92, 44))],
                      outline=NAVY_DARK, width=8 * k)
    for xx in (-190, -32, 128):
        poly_gradient(base, T([(xx, 282), (xx + 62, 282), (xx + 62, 296), (xx, 296)]),
                      [(0, (160, 108, 58)), (1, (120, 78, 38))])

    # abas abertas da caixa
    poly_gradient(base, T([(-238, -108), (0, -238), (-78, -352), (-316, -224)]),
                  [(0, (240, 178, 92)), (1, (201, 123, 45))],
                  outline=NAVY_DARK, width=13 * k)
    poly_gradient(base, T([(238, -108), (0, -238), (78, -352), (316, -224)]),
                  [(0, (255, 205, 110)), (1, (224, 144, 52))],
                  outline=NAVY_DARK, width=13 * k)
    # itens "pulando" da caixa
    sparkle(base, cx - 150 * k, cy - 330 * k, 34 * k, CYAN)
    sparkle(base, cx + 168 * k, cy - 318 * k, 27 * k, AMBER)
    sparkle(base, cx + 8 * k, cy - 368 * k, 22 * k, WHITE)

    # faces da caixa
    poly_gradient(base, T([(-238, -108), (0, 22), (0, 262), (-238, 132)]),
                  [(0, (26, 205, 196)), (1, (8, 122, 130))],
                  outline=NAVY_DARK, width=14 * k)
    poly_gradient(base, T([(238, -108), (0, 22), (0, 262), (238, 132)]),
                  [(0, (255, 196, 26)), (1, (240, 114, 18))],
                  outline=NAVY_DARK, width=14 * k)
    poly_gradient(base, T([(0, -238), (238, -108), (0, 22), (-238, -108)]),
                  [(0, (255, 224, 138)), (1, (255, 183, 64))],
                  outline=NAVY_DARK, width=14 * k)
    # fita adesiva no topo
    d = ImageDraw.Draw(base)
    d.polygon(pts(T([(-22, -222), (22, -222), (22, 6), (-22, 6)])),
              fill=(255, 246, 220, 215))
    d.line(pts(T([(0, -238), (0, 22)])), fill=(160, 100, 30, 160),
           width=int(sc(5 * k)))
    # etiqueta com código de barras na face direita
    d.polygon(pts(T([(118, 96), (214, 44), (214, 128), (118, 180)])),
              fill=(255, 255, 255, 245))
    for i in range(6):
        x = 132 + i * 13
        d.line(pts(T([(x, 96 - i * 7), (x, 152 - i * 7)])),
               fill=NAVY_DARK, width=int(sc((3 if i % 2 else 6) * k)))

    # ponta da seta de fluxo por cima da borda direita da caixa
    d.polygon(pts([arrow_tip, arrow_back1, arrow_back2]), fill=AMBER)
    d.line(pts([arrow_tip, arrow_back1, arrow_back2, arrow_tip]),
           fill=NAVY_DARK, width=int(sc(10 * k)), joint="curve")

    # botão play central (sombra âmbar deslocada + branco com contorno)
    tri = [(-62, 2), (-62, 182), (98, 92)]
    d.polygon(pts(T([(x + 14, y + 14) for x, y in tri])), fill=ORANGE)
    d.polygon(pts(T(tri)), fill=WHITE)
    d.line(pts(T(tri + [tri[0]])), fill=NAVY_DARK,
           width=int(sc(15 * k)), joint="curve")

    # selo de conferência OK
    ox, oy, r = cx + 232 * k, cy + 232 * k, 62 * k
    d.ellipse([sc(ox - r), sc(oy - r), sc(ox + r), sc(oy + r)],
              fill=(20, 160, 90, 255), outline=WHITE, width=int(sc(11 * k)))
    d.line(pts([(ox - 30 * k, oy + 2 * k), (ox - 8 * k, oy + 26 * k),
                (ox + 34 * k, oy - 26 * k)]),
           fill=WHITE, width=int(sc(17 * k)), joint="curve")


def build_logo():
    W, H = 2048, 1024
    img = Image.new("RGBA", (W * S, H * S), (0, 0, 0, 0))
    draw_emblem(img, 472, 512, k=1.0)
    d = ImageDraw.Draw(img)

    # selo "SENAC • ITAPERUNA"
    tag = "SENAC  •  ITAPERUNA"
    tf = font(F_EXTRA_BOLD, 40)
    tw = text_width(tag, tf, tracking=3)
    tx1, ty0, ty1 = 1986, 118, 190
    tx0 = tx1 - tw - 64
    d.rounded_rectangle([sc(tx0), sc(ty0), sc(tx1), sc(ty1)], radius=sc(36),
                        fill=(8, 38, 68, 255), outline=TEAL, width=int(sc(5)))
    sparkle(img, tx0 + 34, (ty0 + ty1) / 2, 15, AMBER)
    m = text_mask(img.size, (tx0 + 58, ty0 + 13), tag, tf, tracking=3)
    paste_color(img, m, WHITE)

    # palavra principal
    wf, wsize = fit_font(F_COND_BLACK_I, "ITAPLAYSE", 1146, start=340)
    draw_word(img, (828, 222), [
        ("ITA", [(0, (255, 255, 255)), (1, (178, 226, 255))]),
        ("PLAY", [(0, (255, 232, 120)), (0.55, (255, 183, 3)), (1, (244, 114, 18))]),
        ("SE", [(0, (120, 240, 230)), (1, (18, 178, 190))]),
    ], wf)

    # faixa MINIGAME LOGÍSTICA
    banner = [(846, 548), (1994, 548), (1952, 700), (804, 700)]
    shadow = Image.new("RGBA", img.size, (0, 0, 0, 0))
    ImageDraw.Draw(shadow).polygon(
        pts([(x + 10, y + 16) for x, y in banner]), fill=(0, 0, 0, 150))
    img.alpha_composite(shadow.filter(ImageFilter.GaussianBlur(sc(9))))
    poly_gradient(img, banner,
                  [(0, (10, 150, 160)), (0.5, (16, 186, 180)), (1, (10, 110, 150))],
                  direction="h", outline=NAVY_DARK, width=10)
    # chevrons âmbar nas pontas da faixa
    clip = Image.new("L", img.size, 0)
    ImageDraw.Draw(clip).polygon(pts(banner), fill=255)
    chev = Image.new("RGBA", img.size, (0, 0, 0, 0))
    cd = ImageDraw.Draw(chev)
    for bx in (820, 1912):
        for i in range(2):
            x = bx + i * 34
            cd.polygon(pts([(x, 556), (x + 26, 624), (x, 692),
                            (x + 30, 692), (x + 56, 624), (x + 30, 556)]),
                       fill=AMBER)
    chev.putalpha(Image.fromarray(
        np.minimum(np.array(chev.split()[3]), np.array(clip)).astype(np.uint8)))
    img.alpha_composite(chev)
    bf, _ = fit_font(F_COND_BLACK_I, "MINIGAME LOGÍSTICA", 900, tracking=4, start=150)
    bw = text_width("MINIGAME LOGÍSTICA", bf, tracking=4)
    bm = text_mask(img.size, (1399 - bw / 2, 566), "MINIGAME LOGÍSTICA", bf,
                   tracking=4)
    paste_color(img, bm, (4, 30, 48, 255), offset=(4, 5))
    paste_color(img, bm, WHITE)

    # sublinha
    sub = "RECEBIMENTO  •  CONFERÊNCIA  •  ESTOQUE"
    sf, _ = fit_font(F_EXTRA_BOLD, sub, 1120, tracking=2, start=64)
    sw = text_width(sub, sf, tracking=2)
    sm = text_mask(img.size, (1399 - sw / 2, 742), sub, sf, tracking=2, stroke=7)
    paste_color(img, sm, NAVY_DARK)
    sm2 = text_mask(img.size, (1399 - sw / 2, 742), sub, sf, tracking=2)
    paste_gradient_mask(img, sm2, [(0, (230, 250, 255)), (1, (140, 220, 240))])

    # barras de velocidade sob a sublinha
    d = ImageDraw.Draw(img)
    x = 1399 - sw / 2
    for ln, col in [(300, AMBER), (210, TEAL), (130, CYAN)]:
        d.polygon(pts([(x, 838), (x + ln, 838), (x + ln - 22, 866), (x - 22, 866)]),
                  fill=col)
        x += ln + 36

    return img.resize((W, H), Image.LANCZOS)


def build_presentation(logo):
    W, H = 2400, 1350
    img = gradient((W * S, H * S),
                   [(0, (13, 58, 92)), (0.5, (8, 36, 66)), (1, (4, 16, 34))],
                   direction="d")
    img.alpha_composite(radial_glow(img.size, (sc(620), sc(640)), sc(950),
                                    (23, 190, 187), 95))
    img.alpha_composite(radial_glow(img.size, (sc(1980), sc(300)), sc(800),
                                    (255, 160, 30), 55))
    d = ImageDraw.Draw(img)
    # grade de pontos
    for gx in range(60, W, 84):
        for gy in range(60, H, 84):
            d.ellipse([sc(gx - 4), sc(gy - 4), sc(gx + 4), sc(gy + 4)],
                      fill=(255, 255, 255, 26))
    # faixas de sinalização (hazard) no rodapé
    for i in range(-2, 34):
        x = i * 92
        col = (242, 194, 48, 255) if i % 2 == 0 else (6, 24, 44, 255)
        d.polygon(pts([(x, H), (x + 46, H), (x + 46 + 34, H - 58), (x + 34, H - 58)]),
                  fill=col)
    d.rectangle([0, sc(H - 64), sc(W), sc(H - 58)], fill=TEAL)
    # logo centralizada
    lw = 2300
    lh = lw * logo.height // logo.width
    big = logo.resize((lw * S, lh * S), Image.LANCZOS)
    img.alpha_composite(big, (int(sc((W - lw) / 2)), int(sc((H - 58 - lh) / 2))))
    # vinheta
    yy, xx = np.mgrid[0:H * S, 0:W * S]
    dist = np.sqrt(((xx - W * S / 2) / (W * S / 2)) ** 2
                   + ((yy - H * S / 2) / (H * S / 2)) ** 2)
    vig = np.zeros((H * S, W * S, 4), dtype=np.uint8)
    vig[:, :, 3] = (np.clip(dist - 0.75, 0, 1) ** 2 * 150).astype(np.uint8)
    img.alpha_composite(Image.fromarray(vig, "RGBA"))
    return img.resize((W, H), Image.LANCZOS)


def build_icon():
    W = H = 1024
    img = gradient((W * S, H * S),
                   [(0, (14, 62, 98)), (0.55, (8, 38, 70)), (1, (4, 18, 38))],
                   direction="d")
    img.alpha_composite(radial_glow(img.size, (sc(512), sc(400)), sc(640),
                                    (23, 190, 187), 100))
    d = ImageDraw.Draw(img)
    for gx in range(70, W, 92):
        for gy in range(70, H, 92):
            d.ellipse([sc(gx - 4), sc(gy - 4), sc(gx + 4), sc(gy + 4)],
                      fill=(255, 255, 255, 24))
    # moldura interna
    d.rounded_rectangle([sc(26), sc(26), sc(W - 26), sc(H - 26)], radius=sc(72),
                        outline=(23, 190, 187, 200), width=int(sc(8)))
    draw_emblem(img, 512, 396, k=0.66, speed_lines=False)
    wf, _ = fit_font(F_COND_BLACK_I, "ITAPLAYSE", 880, start=220)
    ww = text_width("ITAPLAYSE", wf)
    draw_word(img, (512 - ww / 2, 650), [
        ("ITA", [(0, (255, 255, 255)), (1, (178, 226, 255))]),
        ("PLAY", [(0, (255, 232, 120)), (0.55, (255, 183, 3)), (1, (244, 114, 18))]),
        ("SE", [(0, (120, 240, 230)), (1, (18, 178, 190))]),
    ], wf, extrusion=10)
    # faixa inferior
    banner = [(196, 886), (828, 886), (800, 972), (224, 972)]
    poly_gradient(img, banner,
                  [(0, (10, 150, 160)), (1, (10, 110, 150))],
                  direction="h", outline=NAVY_DARK, width=8)
    bf, _ = fit_font(F_COND_BLACK_I, "MINIGAME LOGÍSTICA", 520, tracking=2, start=84)
    bw = text_width("MINIGAME LOGÍSTICA", bf, tracking=2)
    bm = text_mask(img.size, (512 - bw / 2, 900), "MINIGAME LOGÍSTICA", bf, tracking=2)
    paste_color(img, bm, WHITE)
    return img.resize((W, H), Image.LANCZOS)


if __name__ == "__main__":
    logo = build_logo()
    logo_path = os.path.join(BASE, "jogo", "texturas", "logo.png")
    logo.save(logo_path)
    print(logo_path, logo.size, logo.mode)

    pres = build_presentation(logo)
    pres_path = os.path.join(BASE, "design", "logo-itaplayse.png")
    pres.save(pres_path)
    print(pres_path, pres.size, pres.mode)

    icon = build_icon()
    icon_path = os.path.join(BASE, "jogo", "icon.png")
    icon.save(icon_path)
    print(icon_path, icon.size, icon.mode)
