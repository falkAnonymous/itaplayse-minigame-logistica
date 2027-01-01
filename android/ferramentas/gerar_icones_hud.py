#!/usr/bin/env python3
"""Icones originais do HUD Android v3.2, desenhados localmente (PIL).
Silhuetas vetoriais simples: mascara -> contorno escuro dilatado -> preenchimento.
Nenhum asset de terceiros."""
import math, os
from PIL import Image, ImageDraw, ImageFilter

S = 1024
OUT = os.path.expanduser("~/workspace/quest-logistica/android/jogo/texturas")
ESCURO = (16, 34, 46, 255)
CREME = (255, 246, 224, 255)
AMARELO = (255, 201, 60, 255)
TEAL = (46, 196, 166, 255)
PAPELAO = (222, 178, 120, 255)
PAPELAO_ESC = (176, 132, 78, 255)
CINZA = (207, 216, 220, 255)
VERDE = (74, 222, 128, 255)
AZUL = (96, 200, 250, 255)

def mascara():
    return Image.new("L", (S, S), 0)

def camada(base, mask, cor, contorno=26):
    dil = mask.filter(ImageFilter.MaxFilter(contorno * 2 + 1))
    base.paste(Image.new("RGBA", (S, S), ESCURO), (0, 0), dil)
    base.paste(Image.new("RGBA", (S, S), cor), (0, 0), mask)
    return base

def capsula(d, cx, cy, comp, larg, ang_graus):
    """Capsula (retangulo arredondado) centrada, rotacionada."""
    tmp = mascara(); td = ImageDraw.Draw(tmp)
    td.rounded_rectangle([S/2-larg/2, S/2-comp/2, S/2+larg/2, S/2+comp/2], radius=larg/2, fill=255)
    tmp = tmp.rotate(ang_graus, resample=Image.BILINEAR, center=(S/2, S/2))
    # desloca para (cx, cy)
    desloc = Image.new("L", (S, S), 0)
    desloc.paste(tmp, (int(cx - S/2), int(cy - S/2)))
    d.bitmap((0, 0), desloc, fill=255)

def mao_mask():
    m = mascara(); d = ImageDraw.Draw(m)
    # palma
    d.rounded_rectangle([330, 470, 720, 900], radius=130, fill=255)
    # 4 dedos (capsulas verticais, alturas variadas)
    dedos = [(395, 300, 430, 108), (512, 255, 520, 112), (628, 275, 480, 110), (735, 345, 360, 100)]
    for cx, topo, comp, larg in dedos:
        d.rounded_rectangle([cx-larg/2, topo, cx+larg/2, topo+comp], radius=larg/2, fill=255)
    # polegar diagonal
    capsula(d, 300, 640, 380, 118, -42)
    # punho/manga
    d.rounded_rectangle([400, 830, 680, 950], radius=40, fill=255)
    return m

def linhas_dedos(base):
    d = ImageDraw.Draw(base)
    for x in (455, 572, 683):
        d.line([x, 430, x, 610], fill=ESCURO, width=20)
    d.arc([360, 560, 700, 900], start=200, end=330, fill=ESCURO, width=18)
    return base

def caixa_mask(cx=512, cy=470, w=560, h=430):
    m = mascara(); d = ImageDraw.Draw(m)
    d.rounded_rectangle([cx-w/2, cy-h/2, cx+w/2, cy+h/2], radius=36, fill=255)
    return m

def detalhes_caixa(base, cx=512, cy=470, w=560, h=430):
    d = ImageDraw.Draw(base)
    # fita central + tampa
    d.rectangle([cx-52, cy-h/2, cx+52, cy+h/2], fill=PAPELAO_ESC)
    d.line([cx-w/2+10, cy-h/2+96, cx+w/2-10, cy-h/2+96], fill=ESCURO, width=18)
    d.line([cx-52, cy-h/2, cx-52, cy+h/2], fill=ESCURO, width=14)
    d.line([cx+52, cy-h/2, cx+52, cy+h/2], fill=ESCURO, width=14)
    # seta frágil / etiqueta
    d.rounded_rectangle([cx+120, cy+30, cx+225, cy+135], radius=14, fill=CREME, outline=ESCURO, width=12)
    return base

def seta_mask(cx, cy, comp, larg, direcao):  # direcao: -1 sobe, +1 desce
    m = mascara(); d = ImageDraw.Draw(m)
    topo = cy - comp/2; base_y = cy + comp/2
    cab = larg * 1.15
    if direcao < 0:  # ponta em cima
        d.polygon([(cx, topo), (cx-cab, topo+cab*1.15), (cx-cab*0.42, topo+cab*1.15),
                   (cx-cab*0.42, base_y), (cx+cab*0.42, base_y), (cx+cab*0.42, topo+cab*1.15),
                   (cx+cab, topo+cab*1.15)], fill=255)
    else:
        d.polygon([(cx, base_y), (cx-cab, base_y-cab*1.15), (cx-cab*0.42, base_y-cab*1.15),
                   (cx-cab*0.42, topo), (cx+cab*0.42, topo), (cx+cab*0.42, base_y-cab*1.15),
                   (cx+cab, base_y-cab*1.15)], fill=255)
    return m

def salvar(img, nome):
    img.resize((256, 256), Image.LANCZOS).save(os.path.join(OUT, nome))
    print(nome)

# --- mao (interagir)
b = Image.new("RGBA", (S, S), (0,0,0,0)); camada(b, mao_mask(), CREME); linhas_dedos(b)
d = ImageDraw.Draw(b); d.rounded_rectangle([400, 845, 680, 950], radius=36, fill=TEAL, outline=ESCURO, width=18)
salvar(b, "icone_mao.png")

# --- pegar: caixa + seta subindo + maozinha embaixo (concha)
b = Image.new("RGBA", (S, S), (0,0,0,0))
camada(b, caixa_mask(512, 420, 540, 400), PAPELAO); detalhes_caixa(b, 512, 420, 540, 400)
camada(b, seta_mask(512, 300, 300, 150, -1), AMARELO)
m = mascara(); d = ImageDraw.Draw(m)
d.pieslice([240, 560, 784, 1020], start=15, end=165, fill=255)  # concha
camada(b, m, CREME)
d = ImageDraw.Draw(b)
for x in (400, 512, 624):
    d.line([x, 760, x, 860], fill=ESCURO, width=18)
salvar(b, "icone_pegar.png")

# --- soltar: caixa + seta descendo + chao
b = Image.new("RGBA", (S, S), (0,0,0,0))
camada(b, caixa_mask(512, 380, 520, 380), PAPELAO); detalhes_caixa(b, 512, 380, 520, 380)
camada(b, seta_mask(512, 700, 300, 150, +1), AMARELO)
m = mascara(); d = ImageDraw.Draw(m); d.rounded_rectangle([210, 880, 814, 940], radius=30, fill=255)
camada(b, m, CREME)
salvar(b, "icone_soltar.png")

# --- confirmar: check grande
b = Image.new("RGBA", (S, S), (0,0,0,0))
m = mascara(); d = ImageDraw.Draw(m)
d.line([230, 560, 440, 770], fill=255, width=175); d.line([440, 770, 810, 300], fill=255, width=175)
for cx, cy in [(230,560),(440,770),(810,300)]:
    d.ellipse([cx-87, cy-87, cx+87, cy+87], fill=255)
camada(b, m, CREME)
salvar(b, "icone_confirmar.png")

# --- guardar: prateleira com caixa + check
b = Image.new("RGBA", (S, S), (0,0,0,0))
m = mascara(); d = ImageDraw.Draw(m)
d.rounded_rectangle([150, 300, 230, 880], radius=30, fill=255)
d.rounded_rectangle([794, 300, 874, 880], radius=30, fill=255)
d.rounded_rectangle([150, 300, 874, 380], radius=30, fill=255)
d.rounded_rectangle([150, 640, 874, 720], radius=30, fill=255)
camada(b, m, CINZA)
camada(b, caixa_mask(512, 510, 400, 260), PAPELAO); detalhes_caixa(b, 512, 510, 400, 260)
m = mascara(); d = ImageDraw.Draw(m)
d.ellipse([620, 640, 940, 960], fill=255)
camada(b, m, VERDE)
d = ImageDraw.Draw(b)
d.line([700, 800, 765, 870], fill=ESCURO, width=52); d.line([765, 870, 875, 725], fill=ESCURO, width=52)
salvar(b, "icone_guardar.png")

# --- cancelar/devolver: seta de retorno
b = Image.new("RGBA", (S, S), (0,0,0,0))
m = mascara(); d = ImageDraw.Draw(m)
d.arc([250, 250, 820, 820], start=300, end=170, fill=255, width=165)
# ponta da seta no topo-esquerda apontando p/ esquerda
d.polygon([(150, 430), (430, 250), (430, 610)], fill=255)
camada(b, m, CREME)
salvar(b, "icone_cancelar.png")

# --- nota fiscal: documento
b = Image.new("RGBA", (S, S), (0,0,0,0))
m = mascara(); d = ImageDraw.Draw(m)
d.rounded_rectangle([290, 130, 740, 900], radius=42, fill=255)
camada(b, m, CREME)
d = ImageDraw.Draw(b)
d.polygon([(740, 130), (740, 300), (585, 130)], fill=AZUL, outline=ESCURO, width=16)
d.rounded_rectangle([350, 210, 560, 285], radius=16, fill=TEAL)
for i, larg in enumerate([320, 320, 250, 320, 200]):
    y = 360 + i * 92
    d.rounded_rectangle([350, y, 350+larg, y+42], radius=20, fill=(90, 115, 130, 255))
d.ellipse([560, 700, 700, 840], outline=(220, 70, 60, 255), width=26)
d.line([600, 775, 640, 815], fill=(220,70,60,255), width=30); d.line([640, 815, 675, 740], fill=(220,70,60,255), width=30)
salvar(b, "icone_nota.png")

# --- pochete: bolsa de cintura com ziper
b = Image.new("RGBA", (S, S), (0,0,0,0))
m = mascara(); d = ImageDraw.Draw(m)
capsula(d, 512, 300, 760, 105, 90)  # alca/cinto
camada(b, m, CINZA)
m = mascara(); d = ImageDraw.Draw(m)
d.rounded_rectangle([185, 380, 839, 850], radius=170, fill=255)
camada(b, m, TEAL)
d = ImageDraw.Draw(b)
d.arc([185, 380, 839, 850], start=180, end=360, fill=ESCURO, width=20)
d.line([260, 520, 764, 520], fill=ESCURO, width=30)  # ziper
for x in range(300, 740, 56):
    d.line([x, 500, x, 540], fill=CREME, width=16)
d.rounded_rectangle([690, 500, 770, 640], radius=26, fill=AMARELO, outline=ESCURO, width=16)  # cursor
d.ellipse([712, 555, 748, 591], fill=ESCURO)
d.rounded_rectangle([360, 620, 664, 790], radius=70, outline=CREME, width=26)  # bolso frontal
salvar(b, "icone_pochete.png")

# --- pausa: duas barras
b = Image.new("RGBA", (S, S), (0,0,0,0))
m = mascara(); d = ImageDraw.Draw(m)
d.rounded_rectangle([300, 240, 450, 790], radius=55, fill=255)
d.rounded_rectangle([575, 240, 725, 790], radius=55, fill=255)
camada(b, m, CREME)
salvar(b, "icone_pausa.png")

# --- abrir caixa: estilete
b = Image.new("RGBA", (S, S), (0,0,0,0))
m = mascara(); d = ImageDraw.Draw(m)
capsula(d, 470, 580, 700, 210, 45)  # corpo diagonal
camada(b, m, AMARELO)
m = mascara(); d = ImageDraw.Draw(m)
d.polygon([(640, 400), (880, 160), (905, 330), (720, 480)], fill=255)  # lamina
camada(b, m, CINZA)
d = ImageDraw.Draw(b)
capsula(d, 430, 620, 300, 70, 45)  # trilho (desenha em escuro via bitmap)
salvar(b, "icone_abrir.png")

# --- lacrar: rolo de fita
b = Image.new("RGBA", (S, S), (0,0,0,0))
m = mascara(); d = ImageDraw.Draw(m)
d.ellipse([190, 190, 800, 800], fill=255)
camada(b, m, (232, 220, 192, 255))
d = ImageDraw.Draw(b)
d.ellipse([360, 360, 630, 630], fill=PAPELAO_ESC, outline=ESCURO, width=22)
d.ellipse([440, 440, 550, 550], fill=(0,0,0,0))
# tira solta
m = mascara(); d = ImageDraw.Draw(m)
d.polygon([(720, 620), (920, 700), (880, 880), (690, 780)], fill=255)
camada(b, m, (245, 238, 214, 255))
salvar(b, "icone_lacrar.png")

# --- mapa: folha dobrada + pino
b = Image.new("RGBA", (S, S), (0,0,0,0))
m = mascara(); d = ImageDraw.Draw(m)
d.polygon([(170, 300), (400, 210), (400, 760), (170, 850)], fill=255)
d.polygon([(400, 210), (640, 300), (640, 850), (400, 760)], fill=255)
d.polygon([(640, 300), (860, 210), (860, 760), (640, 850)], fill=255)
camada(b, m, CREME)
d = ImageDraw.Draw(b)
d.line([400, 210, 400, 760], fill=ESCURO, width=18); d.line([640, 300, 640, 850], fill=ESCURO, width=18)
d.line([230, 620, 400, 520, 560, 600, 800, 430], fill=TEAL, width=34, joint="curve")
m = mascara(); d = ImageDraw.Draw(m)
d.ellipse([445, 215, 625, 395], fill=255); d.polygon([(470, 360), (600, 360), (535, 540)], fill=255)
camada(b, m, (220, 70, 60, 255))
d = ImageDraw.Draw(b); d.ellipse([500, 270, 570, 340], fill=CREME)
salvar(b, "icone_mapa.png")

# montagem de conferencia
nomes = ["icone_mao","icone_pegar","icone_soltar","icone_confirmar","icone_guardar","icone_cancelar",
         "icone_nota","icone_pochete","icone_pausa","icone_abrir","icone_lacrar","icone_mapa"]
mont = Image.new("RGBA", (256*4, 256*3), (40, 70, 80, 255))
for i, n in enumerate(nomes):
    mont.paste(Image.open(os.path.join(OUT, n+".png")), ((i%4)*256, (i//4)*256),
               Image.open(os.path.join(OUT, n+".png")))
mont.save("/tmp/icones-montagem.png")
print("montagem ok")
