"""Texturas originais do kit de escala (papelão, madeira, metal e etiquetas).

Claude (01/01/2027): geradas por código para não depender de asset externo.
Todas as de material se repetem sem emenda e são pequenas, por causa do Quest.
Uso: python3 gerar_texturas.py   (precisa de numpy e Pillow)
"""
import pathlib
import numpy as np
from PIL import Image, ImageDraw, ImageFont

SAIDA = pathlib.Path(__file__).parent / "texturas"
SAIDA.mkdir(exist_ok=True)
N = 512
rng = np.random.default_rng(20270101)


def ruido(ex, ey, n=N):
    """Ruído suave que se repete; ex/ey = manchas por lado (maior = mais fino)."""
    f = np.fft.fft2(rng.standard_normal((n, n)))
    fx, fy = np.meshgrid(np.fft.fftfreq(n) * n, np.fft.fftfreq(n) * n)
    r = np.fft.ifft2(f * np.exp(-((fx / ex) ** 2 + (fy / ey) ** 2) / 2)).real
    return (r - r.mean()) / r.std()


def salvar_cor(nome, base, variacao):
    img = np.clip(np.array(base)[None, None] + variacao, 0, 255).astype(np.uint8)
    Image.fromarray(img).save(SAIDA / f"{nome}_cor.jpg", quality=88)


def salvar_normal(nome, altura, forca):
    dx = (np.roll(altura, -1, 1) - np.roll(altura, 1, 1)) * forca
    dy = (np.roll(altura, -1, 0) - np.roll(altura, 1, 0)) * forca
    v = np.dstack([-dx, dy, np.ones_like(dx)])
    v /= np.linalg.norm(v, axis=2, keepdims=True)
    Image.fromarray(((v * .5 + .5) * 255).astype(np.uint8)).save(SAIDA / f"{nome}_normal.jpg", quality=92)


def cinza(x, pesos=(1, 1, 1)):
    return x[..., None] * np.array(pesos)


y = np.linspace(0, 2 * np.pi, N, endpoint=False)[:, None] * np.ones((1, N))

# Papelão: ondulação interna quase invisível, fibras e manchas leves
fibra, mancha, ondas = ruido(20, 130), ruido(3, 3), np.sin(y * 64)
salvar_cor("papelao", (176, 132, 88), cinza(fibra * 3.5 + mancha * 4 + ondas * 1.6, (1, .95, .85)))
salvar_normal("papelao", ondas * .5 + fibra * .25, .10)

# Frente da caixa avariada: mancha de vazamento com borda escura, sem transparência
yy, xx = np.mgrid[0:N, 0:N] / N
dist = np.hypot((xx - .36) / 1.25, (yy - .86) / 1.0) + ruido(4, 4) * .022 + ruido(12, 12) * .006
molhado = np.clip((.30 - dist) / .03, 0, 1)
borda = np.exp(-((dist - .285) / .014) ** 2)
salvar_cor("papelao_mancha", (176, 132, 88), cinza(fibra * 3.5 + mancha * 4 + ondas * 1.6 - molhado * 58 - borda * 26, (1, .95, .85)))

# Madeira de palete: veio ao longo de U
veio = ruido(2.2, 60)
faixa = np.sin(y * 9 + ruido(2, 5) * 1.1)
poros = np.clip(ruido(9, 190) - 1.2, 0, None)
salvar_cor("madeira", (182, 145, 100), cinza(veio * 8 + faixa * 7 - poros * 26 + ruido(3, 3) * 5, (1, .92, .8)))
# Palete de avaria: a mesma madeira com tinta vermelha gasta
tinta = cinza(veio * 5 + faixa * 4 - poros * 20, (1, .5, .45)) + cinza(np.clip(ruido(14, 60) - 1.5, 0, 1), (20, 60, 42))
salvar_cor("madeira_vermelha", (162, 38, 32), tinta)
salvar_normal("madeira", veio * .4 + faixa * .3 - poros, .25)

# Metal pintado: casca de laranja leve e desgaste discreto
casca, sujeira = ruido(55, 55), ruido(4, 4)
risco = np.clip(ruido(140, 4) - 2.5, 0, None)
for nome, cor in {"metal_azul": (38, 74, 122), "metal_laranja": (205, 98, 34), "metal_cinza": (118, 124, 130)}.items():
    salvar_cor(nome, cor, cinza(casca * 1.2 + sujeira * 1.8 + risco * 22))
salvar_normal("metal", casca * .5 - risco, .12)

# Tampo da mesa: laminado claro
salvar_cor("tampo", (172, 170, 162), cinza(ruido(120, 120) * 2.5 + ruido(5, 5) * 3))

FONTES = "/usr/share/fonts/truetype/liberation/LiberationSans-Bold.ttf"


def fonte(t):
    try:
        return ImageFont.truetype(FONTES, t)
    except OSError:
        return ImageFont.load_default(t)


def barras(d, x, y0, larg, alt, semente):
    r = np.random.default_rng(semente)
    fim = x + larg
    while x < fim:
        a, b = int(r.integers(2, 7)), int(r.integers(2, 6))
        d.rectangle([x, y0, min(x + a, fim), y0 + alt], fill=(20, 20, 20))
        x += a + b


# Etiquetas: textos em pt-BR, produtos do jogo atual, códigos fictícios
PRODUTOS = [("arroz", "ARROZ 5 kg", "6 pacotes", (196, 150, 40), "A-01"),
            ("feijao", "FEIJÃO 1 kg", "10 pacotes", (126, 66, 38), "A-02"),
            ("leite", "LEITE 1 L", "12 unidades", (44, 110, 176), "B-01"),
            ("cafe", "CAFÉ 500 g", "10 pacotes", (74, 44, 30), "B-02"),
            ("acucar", "AÇÚCAR 1 kg", "10 pacotes", (186, 70, 110), "C-01")]
for i, (arq, nome, qtd, cor, end) in enumerate(PRODUTOS):
    im = Image.new("RGB", (512, 384), (244, 243, 238))
    d = ImageDraw.Draw(im)
    d.rectangle([0, 0, 512, 96], fill=cor)
    d.text((24, 48), nome, font=fonte(62), fill="white", anchor="lm")
    d.text((24, 124), f"Conteúdo: {qtd}", font=fonte(34), fill=(25, 25, 25), anchor="lm")
    d.text((24, 192), "Endereço:", font=fonte(34), fill=(25, 25, 25), anchor="lm")
    d.text((488, 192), end, font=fonte(58), fill=(25, 25, 25), anchor="rm")
    barras(d, 24, 238, 464, 92, 100 + i)
    d.text((256, 356), f"ITAPLAYSE  {1001 + i:06d}", font=fonte(26), fill=(25, 25, 25), anchor="mm")
    im.save(SAIDA / f"etiqueta_{arq}.png", optimize=True)

for end in ["A-01", "A-02", "B-01", "B-02", "C-01", "C-02"]:
    im = Image.new("RGB", (512, 192), (240, 190, 40))
    d = ImageDraw.Draw(im)
    d.rectangle([6, 6, 505, 185], outline=(25, 25, 25), width=8)
    d.text((256, 98), end, font=fonte(150), fill=(25, 25, 25), anchor="mm")
    im.save(SAIDA / f"endereco_{end}.png", optimize=True)
print("texturas:", len(list(SAIDA.iterdir())), "kB:", sum(f.stat().st_size for f in SAIDA.iterdir()) // 1024)
