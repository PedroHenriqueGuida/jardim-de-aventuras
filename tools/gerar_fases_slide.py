#!/usr/bin/env python3
"""Gera as imagens das fases do Slide Puzzle (desenhos originais, feitos por código).

Uso: python3 tools/gerar_fases_slide.py <ne_50m_admin_0_countries.geojson>
Os mapas usam os contornos do Natural Earth (domínio público):
https://github.com/nvkelso/natural-earth-vector  (geojson/ne_50m_admin_0_countries.geojson)
Saída: sdk/PedroOS-App-SDK/apps/deslizar/fases/*.webp (720×720)
"""
import json, math, os, random, sys
from PIL import Image, ImageDraw, ImageFont, ImageFilter

S = 720          # tamanho final
K = 2            # desenha em 2× e reduz (bordas lisas)
W = S * K
OUT = os.path.join(os.path.dirname(__file__), "..", "sdk", "PedroOS-App-SDK", "apps", "deslizar", "fases")
FONT = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"


def canvas(top, bottom):
    im = Image.new("RGB", (W, W))
    d = ImageDraw.Draw(im)
    for y in range(W):
        t = y / W
        d.line([(0, y), (W, y)], fill=tuple(int(top[i] + (bottom[i] - top[i]) * t) for i in range(3)))
    return im, d


def vgrad(d, box, top, bottom):
    x0, y0, x1, y1 = box
    for y in range(int(y0), int(y1)):
        t = (y - y0) / max(1, y1 - y0)
        d.line([(x0, y), (x1, y)], fill=tuple(int(top[i] + (bottom[i] - top[i]) * t) for i in range(3)))


def circle(d, c, r, fill, outline=None, width=0):
    d.ellipse([c[0] - r, c[1] - r, c[0] + r, c[1] + r], fill=fill, outline=outline, width=width)


def save(im, name):
    im = im.resize((S, S), Image.LANCZOS)
    os.makedirs(OUT, exist_ok=True)
    im.save(os.path.join(OUT, name + ".webp"), "WEBP", quality=86, method=6)
    print("ok", name)


def label(d, text, y, size=64, fill=(255, 255, 255), shadow=(0, 0, 0)):
    f = ImageFont.truetype(FONT, size * K)
    w = d.textlength(text, font=f)
    x = (W - w) / 2
    d.text((x + 4 * K, y + 4 * K), text, font=f, fill=shadow)
    d.text((x, y), text, font=f, fill=fill)


# ------------------------------------------------------------------ praia
def praia():
    im, d = canvas((70, 170, 240), (190, 230, 255))
    circle(d, (W * 0.78, W * 0.2), W * 0.09, (255, 230, 90))
    circle(d, (W * 0.78, W * 0.2), W * 0.12, None, (255, 240, 150), 6 * K)
    for cx, cy, s in [(0.22, 0.16, 1.0), (0.45, 0.1, 0.7)]:
        for dx, r in [(-0.05, 0.04), (0, 0.055), (0.05, 0.04)]:
            circle(d, (W * (cx + dx * s), W * cy), W * r * s, (255, 255, 255))
    horizon = W * 0.48
    vgrad(d, (0, horizon, W, W * 0.72), (20, 120, 200), (60, 200, 210))
    for k in range(9):
        y = horizon + 20 * K + k * 34 * K
        for x in range(-40, W, 90 * K):
            d.arc([x, y, x + 80 * K, y + 24 * K], 200, 340, fill=(220, 245, 255), width=3 * K)
    d.polygon([(0, W * 0.7), (W * 0.3, W * 0.66), (W * 0.7, W * 0.69), (W, W * 0.64), (W, W), (0, W)], fill=(240, 210, 150))
    d.polygon([(0, W * 0.7), (W * 0.3, W * 0.66), (W * 0.7, W * 0.69), (W, W * 0.64), (W, W * 0.67), (W * 0.7, W * 0.72), (W * 0.3, W * 0.69), (0, W * 0.73)], fill=(255, 255, 255))
    # coqueiro
    trunk = [(W * 0.12 + math.sin(t / 10) * W * 0.04 * t / 10, W * 0.9 - t * W * 0.045) for t in range(11)]
    d.line(trunk, fill=(150, 100, 55), width=26 * K, joint="curve")
    top = trunk[-1]
    for a in range(0, 360, 45):
        r = math.radians(a)
        pts = [top]
        for k in range(1, 9):
            pts.append((top[0] + math.cos(r) * k * 22 * K, top[1] + math.sin(r) * k * 22 * K * 0.6 + (k * k) * 2.2 * K))
        d.line(pts, fill=(40, 150, 60), width=18 * K, joint="curve")
    for k in range(3):
        circle(d, (top[0] - 12 * K + k * 14 * K, top[1] + 16 * K), 11 * K, (110, 70, 35))
    # guarda-sol e toalha
    c = (W * 0.68, W * 0.74)
    d.line([c, (c[0] + 30 * K, c[1] + 150 * K)], fill=(80, 80, 90), width=7 * K)
    for k in range(6):
        a0 = 180 + k * 30
        d.pieslice([c[0] - 150 * K, c[1] - 90 * K, c[0] + 150 * K, c[1] + 90 * K], a0, a0 + 30, fill=(230, 60, 60) if k % 2 == 0 else (255, 255, 255))
    d.rounded_rectangle([W * 0.38, W * 0.82, W * 0.6, W * 0.92], radius=10 * K, fill=(70, 140, 230))
    for k in range(4):
        d.rectangle([W * 0.38, W * 0.835 + k * 18 * K, W * 0.6, W * 0.843 + k * 18 * K], fill=(255, 220, 60))
    # bola
    circle(d, (W * 0.86, W * 0.9), 34 * K, (255, 255, 255))
    d.pieslice([W * 0.86 - 34 * K, W * 0.9 - 34 * K, W * 0.86 + 34 * K, W * 0.9 + 34 * K], 0, 120, fill=(240, 70, 70))
    d.pieslice([W * 0.86 - 34 * K, W * 0.9 - 34 * K, W * 0.86 + 34 * K, W * 0.9 + 34 * K], 120, 240, fill=(60, 120, 230))
    # gaivotas
    for x, y in [(0.35, 0.28), (0.42, 0.24), (0.55, 0.3)]:
        d.arc([W * x - 30 * K, W * y, W * x, W * y + 20 * K], 200, 340, fill=(40, 40, 60), width=4 * K)
        d.arc([W * x, W * y, W * x + 30 * K, W * y + 20 * K], 200, 340, fill=(40, 40, 60), width=4 * K)
    save(im, "praia")


# ------------------------------------------------------------------ gelo
def gelo():
    im, d = canvas((10, 20, 60), (60, 110, 170))
    rnd = random.Random(3)
    for k in range(120):
        circle(d, (rnd.random() * W, rnd.random() * W * 0.45), rnd.choice([1, 2, 2, 3]) * K, (255, 255, 255))
    # aurora
    for band, col in enumerate([(80, 255, 170), (120, 220, 255), (190, 120, 255)]):
        layer = Image.new("RGBA", (W, W), (0, 0, 0, 0))
        ld = ImageDraw.Draw(layer)
        pts = []
        for x in range(0, W + 1, 20):
            pts.append((x, W * (0.18 + 0.05 * band) + math.sin(x / W * 7 + band) * W * 0.06))
        ld.line(pts, fill=col + (160,), width=40 * K, joint="curve")
        layer = layer.filter(ImageFilter.GaussianBlur(18 * K))
        im.paste(layer, (0, 0), layer)
    d = ImageDraw.Draw(im)
    # montanhas
    d.polygon([(0, W * 0.62), (W * 0.18, W * 0.36), (W * 0.36, W * 0.58), (W * 0.55, W * 0.32), (W * 0.78, W * 0.6), (W * 0.9, W * 0.42), (W, W * 0.55), (W, W * 0.7), (0, W * 0.7)], fill=(120, 150, 200))
    for peak in [(0.18, 0.36), (0.55, 0.32), (0.9, 0.42)]:
        px, py = W * peak[0], W * peak[1]
        d.polygon([(px, py), (px - 70 * K, py + 80 * K), (px - 30 * K, py + 66 * K), (px, py + 86 * K), (px + 35 * K, py + 64 * K), (px + 70 * K, py + 80 * K)], fill=(245, 250, 255))
    vgrad(d, (0, W * 0.66, W, W), (235, 245, 255), (200, 220, 240))
    # iglu
    c = (W * 0.3, W * 0.84)
    d.pieslice([c[0] - 150 * K, c[1] - 130 * K, c[0] + 150 * K, c[1] + 130 * K], 180, 360, fill=(250, 252, 255), outline=(170, 190, 220), width=4 * K)
    for k in range(1, 4):
        y = c[1] - k * 32 * K
        hw = math.sqrt(max(0, 1 - ((c[1] - y) / (130 * K)) ** 2)) * 150 * K
        d.line([(c[0] - hw, y), (c[0] + hw, y)], fill=(170, 190, 220), width=3 * K)
    d.pieslice([c[0] - 50 * K, c[1] - 70 * K, c[0] + 50 * K, c[1] + 70 * K], 180, 360, fill=(60, 80, 120))
    # pinguim
    p = (W * 0.72, W * 0.82)
    d.ellipse([p[0] - 55 * K, p[1] - 90 * K, p[0] + 55 * K, p[1] + 90 * K], fill=(25, 25, 35))
    d.ellipse([p[0] - 38 * K, p[1] - 50 * K, p[0] + 38 * K, p[1] + 82 * K], fill=(255, 255, 255))
    circle(d, (p[0], p[1] - 95 * K), 42 * K, (25, 25, 35))
    for ex in (-15, 15):
        circle(d, (p[0] + ex * K, p[1] - 100 * K), 9 * K, (255, 255, 255))
        circle(d, (p[0] + ex * K + 2 * K, p[1] - 99 * K), 4 * K, (0, 0, 0))
    d.polygon([(p[0] - 12 * K, p[1] - 85 * K), (p[0] + 12 * K, p[1] - 85 * K), (p[0], p[1] - 66 * K)], fill=(255, 160, 40))
    for fx in (-30, 30):
        d.ellipse([p[0] + fx * K - 22 * K, p[1] + 80 * K, p[0] + fx * K + 22 * K, p[1] + 96 * K], fill=(255, 160, 40))
    # flocos
    for k in range(40):
        x, y, r = rnd.random() * W, rnd.random() * W, rnd.choice([4, 6, 8]) * K
        for a in range(0, 180, 60):
            dx, dy = math.cos(math.radians(a)) * r, math.sin(math.radians(a)) * r
            d.line([(x - dx, y - dy), (x + dx, y + dy)], fill=(255, 255, 255), width=2 * K)
    save(im, "gelo")


# ------------------------------------------------------------------ fundo do mar
def mar():
    im, d = canvas((30, 140, 200), (5, 30, 80))
    rnd = random.Random(5)
    layer = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    ld = ImageDraw.Draw(layer)
    for k in range(6):
        x = rnd.random() * W
        ld.polygon([(x - 40 * K, 0), (x + 40 * K, 0), (x + 200 * K, W * 0.8), (x + 80 * K, W * 0.8)], fill=(255, 255, 255, 22))
    im.paste(layer, (0, 0), layer)
    d = ImageDraw.Draw(im)
    vgrad(d, (0, W * 0.85, W, W), (220, 190, 130), (170, 140, 90))
    # algas e corais
    for k in range(10):
        x = rnd.random() * W
        pts = [(x + math.sin(t * 0.7 + k) * 14 * K, W * 0.92 - t * 22 * K) for t in range(rnd.randint(10, 18))]
        d.line(pts, fill=(40, 160, 90), width=12 * K, joint="curve")
    for x in [0.12, 0.45, 0.82]:
        base = (W * x, W * 0.88)
        col = rnd.choice([(255, 110, 140), (255, 150, 80), (200, 90, 220)])
        for a in range(-60, 61, 30):
            r = math.radians(a - 90)
            tip = (base[0] + math.cos(r) * 110 * K, base[1] + math.sin(r) * 110 * K)
            d.line([base, tip], fill=col, width=18 * K)
            circle(d, tip, 14 * K, col)
    # peixes
    def fish(c, s, col, flip=False):
        sx = -1 if flip else 1
        d.ellipse([c[0] - 60 * s, c[1] - 32 * s, c[0] + 60 * s, c[1] + 32 * s], fill=col)
        d.polygon([(c[0] - sx * 55 * s, c[1]), (c[0] - sx * 100 * s, c[1] - 34 * s), (c[0] - sx * 100 * s, c[1] + 34 * s)], fill=col)
        for k in range(2):
            d.line([(c[0] - sx * (10 - k * 25) * s, c[1] - 30 * s), (c[0] - sx * (10 - k * 25) * s, c[1] + 30 * s)], fill=(255, 255, 255), width=int(8 * s))
        circle(d, (c[0] + sx * 32 * s, c[1] - 8 * s), 9 * s, (255, 255, 255))
        circle(d, (c[0] + sx * 34 * s, c[1] - 8 * s), 4 * s, (0, 0, 0))
    fish((W * 0.3, W * 0.3), 1.3 * K, (255, 140, 30))
    fish((W * 0.7, W * 0.45), 1.0 * K, (255, 220, 50), True)
    fish((W * 0.55, W * 0.18), 0.8 * K, (90, 200, 255))
    fish((W * 0.22, W * 0.6), 0.9 * K, (240, 90, 120), True)
    # água-viva
    j = (W * 0.82, W * 0.2)
    d.pieslice([j[0] - 70 * K, j[1] - 60 * K, j[0] + 70 * K, j[1] + 60 * K], 180, 360, fill=(230, 160, 255))
    for k in range(5):
        x = j[0] - 50 * K + k * 25 * K
        d.line([(x + math.sin(t + k) * 8 * K, j[1] + t * 16 * K) for t in range(10)], fill=(230, 160, 255), width=5 * K, joint="curve")
    # bolhas e estrela-do-mar
    for k in range(30):
        c = (rnd.random() * W, rnd.random() * W * 0.8)
        circle(d, c, rnd.choice([5, 8, 12]) * K, None, (200, 240, 255), 2 * K)
    st = (W * 0.66, W * 0.93)
    pts = [(st[0] + math.cos(math.radians(-90 + i * 36)) * (50 if i % 2 == 0 else 20) * K, st[1] + math.sin(math.radians(-90 + i * 36)) * (50 if i % 2 == 0 else 20) * K) for i in range(10)]
    d.polygon(pts, fill=(255, 120, 80))
    save(im, "mar")


# ------------------------------------------------------------------ espaço
def espaco():
    im, d = canvas((5, 5, 25), (25, 10, 50))
    rnd = random.Random(7)
    # nebulosa
    layer = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    ld = ImageDraw.Draw(layer)
    for k in range(14):
        c = (W * 0.3 + rnd.random() * W * 0.5, W * 0.25 + rnd.random() * W * 0.3)
        circle(ld, c, rnd.randint(80, 200) * K, rnd.choice([(200, 60, 200, 60), (60, 120, 255, 60), (255, 80, 120, 50)]))
    layer = layer.filter(ImageFilter.GaussianBlur(40 * K))
    im.paste(layer, (0, 0), layer)
    d = ImageDraw.Draw(im)
    for k in range(260):
        c = (rnd.random() * W, rnd.random() * W)
        r = rnd.choice([1, 1, 2, 3]) * K
        circle(d, c, r, (255, 255, 255) if rnd.random() < 0.8 else (255, 220, 150))
    # planeta com anel
    p = (W * 0.68, W * 0.62)
    d.ellipse([p[0] - 250 * K, p[1] - 60 * K, p[0] + 250 * K, p[1] + 60 * K], outline=(230, 200, 150), width=16 * K)
    circle(d, p, 150 * K, (230, 150, 80))
    for k in range(5):
        y = p[1] - 120 * K + k * 55 * K
        hw = math.sqrt(max(0, (150 * K) ** 2 - (y - p[1]) ** 2))
        d.line([(p[0] - hw, y), (p[0] + hw, y)], fill=(200, 110, 60), width=14 * K)
    d.arc([p[0] - 250 * K, p[1] - 60 * K, p[0] + 250 * K, p[1] + 60 * K], 0, 180, fill=(240, 215, 170), width=16 * K)
    # planetinhas
    circle(d, (W * 0.18, W * 0.2), 70 * K, (90, 160, 255))
    circle(d, (W * 0.15, W * 0.18), 22 * K, (140, 200, 255))
    circle(d, (W * 0.9, W * 0.15), 40 * K, (180, 180, 190))
    for c, r in [((W * 0.88, W * 0.13), 8), ((W * 0.92, W * 0.18), 6)]:
        circle(d, c, r * K, (140, 140, 150))
    # foguete
    r0 = (W * 0.25, W * 0.72)
    ang = math.radians(-35)
    def rot(x, y):
        return (r0[0] + x * math.cos(ang) - y * math.sin(ang), r0[1] + x * math.sin(ang) + y * math.cos(ang))
    body = [rot(0, -110 * K), rot(40 * K, -40 * K), rot(40 * K, 80 * K), rot(-40 * K, 80 * K), rot(-40 * K, -40 * K)]
    d.polygon([rot(0, 80 * K), rot(-30 * K, 200 * K), rot(0, 160 * K), rot(30 * K, 200 * K)], fill=(255, 160, 40))
    d.polygon(body, fill=(240, 240, 250))
    d.polygon([rot(40 * K, 30 * K), rot(80 * K, 100 * K), rot(40 * K, 80 * K)], fill=(230, 60, 60))
    d.polygon([rot(-40 * K, 30 * K), rot(-80 * K, 100 * K), rot(-40 * K, 80 * K)], fill=(230, 60, 60))
    circle(d, rot(0, -20 * K), 20 * K, (80, 180, 255), (60, 60, 80), 5 * K)
    save(im, "espaco")


# ------------------------------------------------------------------ alienígenas
def aliens():
    im, d = canvas((20, 5, 45), (90, 40, 110))
    rnd = random.Random(11)
    for k in range(150):
        circle(d, (rnd.random() * W, rnd.random() * W * 0.6), rnd.choice([1, 2]) * K, (255, 255, 255))
    circle(d, (W * 0.15, W * 0.15), 60 * K, (180, 255, 150))
    circle(d, (W * 0.12, W * 0.13), 60 * K, (20, 5, 45))
    # chão alienígena
    d.polygon([(0, W * 0.75), (W * 0.25, W * 0.7), (W * 0.5, W * 0.76), (W * 0.8, W * 0.69), (W, W * 0.74), (W, W), (0, W)], fill=(60, 140, 90))
    for k in range(8):
        c = (rnd.random() * W, W * 0.8 + rnd.random() * W * 0.18)
        d.ellipse([c[0] - 40 * K, c[1] - 12 * K, c[0] + 40 * K, c[1] + 12 * K], fill=(40, 110, 70))
    # raio do disco
    layer = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    ld = ImageDraw.Draw(layer)
    ld.polygon([(W * 0.52, W * 0.33), (W * 0.62, W * 0.33), (W * 0.78, W * 0.86), (W * 0.36, W * 0.86)], fill=(200, 255, 150, 90))
    layer = layer.filter(ImageFilter.GaussianBlur(6 * K))
    im.paste(layer, (0, 0), layer)
    d = ImageDraw.Draw(im)
    # disco voador
    u = (W * 0.57, W * 0.3)
    d.ellipse([u[0] - 90 * K, u[1] - 90 * K, u[0] + 90 * K, u[1] + 20 * K], fill=(150, 220, 255), outline=(220, 245, 255), width=4 * K)
    d.ellipse([u[0] - 220 * K, u[1] - 30 * K, u[0] + 220 * K, u[1] + 60 * K], fill=(160, 165, 185))
    d.ellipse([u[0] - 220 * K, u[1] - 10 * K, u[0] + 220 * K, u[1] + 40 * K], fill=(120, 125, 145))
    for k in range(7):
        circle(d, (u[0] - 150 * K + k * 50 * K, u[1] + 14 * K), 12 * K, (255, 230, 80) if k % 2 == 0 else (255, 90, 160))
    # ETs
    def et(c, s, col):
        d.ellipse([c[0] - 45 * s, c[1] - 10 * s, c[0] + 45 * s, c[1] + 110 * s], fill=col)
        d.ellipse([c[0] - 60 * s, c[1] - 100 * s, c[0] + 60 * s, c[1] + 10 * s], fill=col)
        for ex in (-25, 25):
            d.ellipse([c[0] + ex * s - 20 * s, c[1] - 60 * s, c[0] + ex * s + 20 * s, c[1] - 25 * s], fill=(10, 10, 20))
            circle(d, (c[0] + ex * s - 6 * s, c[1] - 50 * s), 5 * s, (255, 255, 255))
        for ax in (-30, 30):
            d.line([(c[0] + ax * s * 0.6, c[1] - 95 * s), (c[0] + ax * s, c[1] - 150 * s)], fill=col, width=int(6 * s))
            circle(d, (c[0] + ax * s, c[1] - 150 * s), 12 * s, (255, 230, 80))
        d.arc([c[0] - 20 * s, c[1] - 20 * s, c[0] + 20 * s, c[1] + 0 * s], 20, 160, fill=(20, 60, 30), width=int(5 * s))
        for ax in (-1, 1):
            d.line([(c[0] + ax * 40 * s, c[1] + 30 * s), (c[0] + ax * 85 * s, c[1] - 10 * s)], fill=col, width=int(14 * s))
    et((W * 0.2, W * 0.66), 1.2 * K, (120, 230, 110))
    et((W * 0.86, W * 0.7), 1.0 * K, (150, 120, 255))
    et((W * 0.57, W * 0.73), 0.8 * K, (255, 150, 90))
    save(im, "aliens")


# ------------------------------------------------------------------ mapas
def load_countries(path):
    data = json.load(open(path))
    out = {}
    for f in data["features"]:
        name = f["properties"]["NAME"]
        g = f["geometry"]
        polys = g["coordinates"] if g["type"] == "MultiPolygon" else [g["coordinates"]]
        out[name] = [p[0] for p in polys]   # só o anel externo
    return out


def draw_map(countries, name, title, view, colors, highlight, capitals, fname, kx=None):
    lon0, lon1, lat0, lat1 = view
    im, d = canvas((70, 150, 215), (40, 110, 185))
    latc = math.radians((lat0 + lat1) / 2)
    kx = math.cos(latc) if kx is None else kx   # no mundo, achata a largura para caber no quadrado
    span_x = (lon1 - lon0) * kx
    span_y = lat1 - lat0
    scale = W * 0.8 / max(span_x, span_y)
    ox = W / 2 - (lon0 + lon1) / 2 * kx * scale
    oy = W * 0.575 + (lat0 + lat1) / 2 * scale

    def P(lon, lat):
        return (ox + lon * kx * scale, oy - lat * scale)

    # grade de latitude/longitude
    step = 10 if span_y > 30 else (2 if span_y < 10 else 5)
    for lon in range(int(lon0) // step * step - step, int(lon1) + step * 2, step):
        d.line([P(lon, lat0 - 30), P(lon, lat1 + 30)], fill=(110, 175, 230), width=2 * K)
    for lat in range(int(lat0) // step * step - step, int(lat1) + step * 2, step):
        d.line([P(lon0 - 60, lat), P(lon1 + 60, lat)], fill=(110, 175, 230), width=2 * K)
    i = 0
    for cname, polys in countries.items():
        if cname == highlight:
            continue
        col = colors[i % len(colors)]
        i += 1
        for ring in polys:
            pts = [P(x, y) for x, y in ring]
            if len(pts) > 2:
                d.polygon(pts, fill=col, outline=(150, 140, 120))
    for ring in countries.get(highlight, []):
        pts = [P(x, y) for x, y in ring]
        if len(pts) > 2:
            d.polygon(pts, fill=(60, 170, 80) if highlight != "Portugal" else (200, 50, 60), outline=(255, 255, 255))
            d.line(pts + [pts[0]], fill=(255, 255, 255), width=4 * K)
    f = ImageFont.truetype(FONT, 26 * K)
    for cap in capitals:
        cname, lon, lat = cap[0], cap[1], cap[2]
        c = P(lon, lat)
        circle(d, c, 9 * K, (255, 255, 255), (30, 30, 30), 3 * K)
        circle(d, c, 4 * K, (220, 30, 30))
        tx = c[0] + 14 * K
        if len(cap) > 3 and cap[3] == "esq":          # rótulo à esquerda do ponto
            tx = c[0] - 14 * K - d.textlength(cname, font=f)
        d.text((tx + 2 * K, c[1] - 16 * K + 2 * K), cname, font=f, fill=(0, 0, 0))
        d.text((tx, c[1] - 16 * K), cname, font=f, fill=(255, 255, 255))
    # rosa dos ventos
    rc = (W * 0.88, W * 0.86)
    d.polygon([(rc[0], rc[1] - 50 * K), (rc[0] + 14 * K, rc[1]), (rc[0], rc[1] + 50 * K), (rc[0] - 14 * K, rc[1])], fill=(255, 255, 255), outline=(40, 40, 60))
    d.polygon([(rc[0] - 50 * K, rc[1]), (rc[0], rc[1] - 14 * K), (rc[0] + 50 * K, rc[1]), (rc[0], rc[1] + 14 * K)], fill=(230, 230, 240), outline=(40, 40, 60))
    d.polygon([(rc[0], rc[1] - 50 * K), (rc[0] + 14 * K, rc[1]), (rc[0] - 14 * K, rc[1])], fill=(220, 50, 50))
    f2 = ImageFont.truetype(FONT, 24 * K)
    d.text((rc[0] - 8 * K, rc[1] - 86 * K), "N", font=f2, fill=(255, 255, 255))
    d.rectangle([0, 0, W, 120 * K], fill=(20, 40, 80))
    label(d, title, 22 * K, 64)
    save(im, fname)


def mapas(geo):
    countries = load_countries(geo)
    soft = [(238, 226, 190), (226, 214, 175), (232, 220, 198), (220, 228, 190), (240, 214, 186)]
    draw_map(countries, "Portugal", "PORTUGAL", (-10.6, -5.6, 36.6, 42.4), soft, "Portugal",
             [("Lisboa", -9.14, 38.72), ("Porto", -8.61, 41.15), ("Faro", -7.93, 37.02)], "portugal")
    draw_map(countries, "Brazil", "BRASIL", (-75, -33, -34.5, 6.5), soft, "Brazil",
             [("Brasília", -47.88, -15.79), ("São Paulo", -46.63, -23.55), ("Manaus", -60.02, -3.12), ("Salvador", -38.5, -12.97, "esq")], "brasil")
    # mundo: cada país de uma cor
    vivid = [(240, 120, 120), (250, 190, 90), (250, 230, 120), (140, 210, 120), (110, 200, 210),
             (140, 160, 240), (200, 140, 230), (240, 150, 200), (180, 220, 150), (230, 180, 140)]
    w = {k: v for k, v in countries.items() if k != "Antarctica"}
    draw_map(w, None, "O MUNDO", (-168, 178, -56, 78), vivid, None,
             [("Brasil", -51, -12), ("Portugal", -8, 39.5, "esq"), ("Japão", 138, 37, "esq")], "mundo", kx=0.42)


if __name__ == "__main__":
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    praia()
    gelo()
    mar()
    espaco()
    aliens()
    mapas(sys.argv[1])
