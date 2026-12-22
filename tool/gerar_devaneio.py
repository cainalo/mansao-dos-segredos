#!/usr/bin/env python3
"""Mídia do DEVANEIO (2026-12-22): capa e trilhas próprias.

Tudo procedural e original, sem amostras nem arte de terceiros:
- Capa (1200x675 WebP): arquipélago de sonhos desenhado com PIL —
  noite índigo, lua crescente, ilhas flutuantes com cachoeira,
  baleia nadando no céu, porta suspensa e cartas em leque.
- Trilhas por momento (escrita/votação/revelação/pódio): caixa de
  música/celesta e harpa sintetizadas, escala maior sonhadora,
  loops fechados com cauda dobrada. OGG Vorbis via ffmpeg.

Rode com: python3 tool/gerar_devaneio.py
"""

import math
import os
import random
import subprocess
import wave

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SR = 44100

NOITE = (20, 16, 51)
NOITE_CLARA = (42, 27, 94)
INDIGO = (61, 44, 141)
LAVANDA = (184, 169, 232)
LUA = (246, 196, 83)
LUA_CLARA = (255, 227, 163)
CORAL = (255, 122, 102)
TURQUESA = (46, 196, 182)
CREME = (255, 243, 220)
TINTA = (34, 18, 67)


def capa():
    w, h = 1200, 675
    img = Image.new("RGB", (w, h), NOITE)
    d = ImageDraw.Draw(img, "RGBA")
    for y in range(h):
        t = y / h
        cor = tuple(
            int(NOITE_CLARA[i] + (NOITE[i] - NOITE_CLARA[i]) * t) for i in range(3)
        )
        d.line([(0, y), (w, y)], fill=cor)
    # Brilho quente difuso (sem faixa dura de horizonte).
    brilho = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    bd = ImageDraw.Draw(brilho)
    bd.ellipse([w * 0.18, h * 0.52, w * 0.86, h * 1.12], fill=(255, 122, 102, 52))
    img = Image.alpha_composite(
        img.convert("RGBA"), brilho.filter(ImageFilter.GaussianBlur(70))
    )
    d = ImageDraw.Draw(img, "RGBA")
    rng = random.Random(23)
    for _ in range(300):
        x, y = rng.random() * w, rng.random() * h * 0.82
        r = rng.random() * 2 + 0.6
        d.ellipse([x - r, y - r, x + r, y + r], fill=(255, 243, 220, 190))
    # Lua crescente com halo suave.
    lua = (w * 0.84, h * 0.19)
    halo = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    hd = ImageDraw.Draw(halo)
    hd.ellipse([lua[0] - 105, lua[1] - 105, lua[0] + 105, lua[1] + 105],
               fill=LUA + (70,))
    img = Image.alpha_composite(img, halo.filter(ImageFilter.GaussianBlur(36)))
    d = ImageDraw.Draw(img, "RGBA")
    d.ellipse([lua[0] - 62, lua[1] - 62, lua[0] + 62, lua[1] + 62], fill=LUA_CLARA)
    d.ellipse([lua[0] - 28, lua[1] - 78, lua[0] + 80, lua[1] + 48], fill=NOITE_CLARA)

    def ilha(cx, cy, largura):
        # Rocha facetada em três tons, grama irregular, cachoeira.
        topo = cy
        d.polygon([(cx - largura / 2, topo), (cx - largura * 0.1, topo),
                   (cx - largura * 0.02, topo + largura * 0.72),
                   (cx - largura * 0.3, topo + largura * 0.34)], fill=(48, 36, 104, 255))
        d.polygon([(cx - largura * 0.1, topo), (cx + largura * 0.22, topo),
                   (cx + largura * 0.1, topo + largura * 0.5),
                   (cx - largura * 0.02, topo + largura * 0.72)], fill=(70, 52, 140, 255))
        d.polygon([(cx + largura * 0.22, topo), (cx + largura / 2, topo),
                   (cx + largura * 0.34, topo + largura * 0.3),
                   (cx + largura * 0.1, topo + largura * 0.5)], fill=(92, 70, 168, 255))
        for dx, r in [(-0.34, 0.17), (-0.1, 0.2), (0.16, 0.19), (0.36, 0.14)]:
            d.ellipse([cx + largura * dx - largura * r, topo - largura * 0.075,
                       cx + largura * dx + largura * r, topo + largura * 0.045],
                      fill=(36, 138, 86, 255))
        for dx, alpha in [(-0.05, 120), (0.0, 190), (0.05, 120)]:
            d.line([(cx + largura * dx, topo + largura * 0.1),
                    (cx + largura * dx, topo + largura * 1.18)],
                   fill=TURQUESA + (alpha,), width=max(2, int(largura * 0.028)))

    ilha(w * 0.16, h * 0.44, 250)
    ilha(w * 0.52, h * 0.32, 175)
    ilha(w * 0.9, h * 0.6, 205)
    ilha(w * 0.33, h * 0.74, 140)
    # Árvore de copa em aglomerados.
    d.polygon([(w * 0.152, h * 0.44), (w * 0.168, h * 0.44),
               (w * 0.163, h * 0.3), (w * 0.157, h * 0.3)], fill=TINTA)
    for (tx, ty, tr) in [(0.125, 0.26, 46), (0.16, 0.21, 58), (0.198, 0.26, 44),
                         (0.16, 0.28, 48)]:
        d.ellipse([w * tx - tr, h * ty - tr, w * tx + tr, h * ty + tr],
                  fill=(36, 138, 86))
    # Porta suspensa em arco, com luz dentro e degraus flutuantes.
    px, py = w * 0.52, h * 0.32
    d.rounded_rectangle([px - 34, py - 118, px + 34, py], 34, fill=CORAL)
    d.rounded_rectangle([px - 23, py - 106, px + 23, py], 23, fill=LUA_CLARA)
    d.ellipse([px + 8, py - 52, px + 17, py - 43], fill=TINTA)
    for i in range(3):
        sx = px - 52 - i * 34
        sy = py + 16 + i * 22
        d.rounded_rectangle([sx, sy, sx + 40, sy + 9], 4, fill=LAVANDA + (220,))
    # Baleia nadando no céu, barriga clara e barbatana.
    bx, by = w * 0.63, h * 0.52
    d.polygon([(bx + 128, by - 10), (bx + 198, by - 62), (bx + 190, by + 26)],
              fill=(55, 87, 158))
    d.ellipse([bx - 152, by - 48, bx + 150, by + 48], fill=(55, 87, 158))
    d.pieslice([bx - 140, by - 30, bx + 130, by + 58], 8, 172, fill=(148, 184, 232))
    d.polygon([(bx - 6, by + 30), (bx + 34, by + 30), (bx + 8, by + 72)],
              fill=(55, 87, 158))
    d.ellipse([bx - 116, by - 18, bx - 100, by - 2], fill=(255, 255, 255))
    d.arc([bx - 134, by - 8, bx - 72, by + 32], 15, 125, fill=(255, 255, 255), width=5)
    # Cartas em leque, inteiras, com ilha e lua desenhadas.
    for dx, giro, cor in [(-138, -13, TURQUESA), (0, 0, LUA), (138, 13, CORAL)]:
        carta = Image.new("RGBA", (156, 218), (0, 0, 0, 0))
        cd = ImageDraw.Draw(carta)
        cd.rounded_rectangle([4, 4, 152, 214], 16, fill=cor, outline=TINTA, width=6)
        cd.polygon([(28, 128), (62, 128), (78, 182), (48, 148)], fill=TINTA + (200,))
        cd.polygon([(62, 128), (128, 128), (96, 158), (78, 182)], fill=TINTA + (150,))
        cd.ellipse([24, 116, 132, 140], fill=(36, 138, 86))
        cd.ellipse([102, 34, 138, 70], fill=CREME)
        cd.ellipse([114, 27, 146, 64], fill=cor)
        carta = carta.rotate(giro, expand=True, resample=Image.BICUBIC)
        img.paste(carta, (int(w / 2 + dx - carta.width / 2), int(h - 252)), carta)
    # Nuvens baixas.
    nuvem = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    nd = ImageDraw.Draw(nuvem)
    for x in (0.12, 0.45, 0.8):
        nd.ellipse([w * x - 260, h * 0.92, w * x + 260, h * 1.1],
                   fill=LAVANDA + (55,))
    img = Image.alpha_composite(img, nuvem.filter(ImageFilter.GaussianBlur(18)))
    destino = os.path.join(RAIZ, "assets", "images", "devaneio")
    os.makedirs(destino, exist_ok=True)
    caminho = os.path.join(destino, "capa.webp")
    img.convert("RGB").save(caminho, "WEBP", quality=86)
    print("capa:", caminho, os.path.getsize(caminho))


def freq(midi):
    return 440.0 * 2 ** ((midi - 69) / 12)


def nota(midi, dur, perfil="caixa", ganho=0.5):
    perfis = {
        # Caixa de música: parciais altas, decaimento médio.
        "caixa": ([(1, 1), (3.01, 0.35), (5.43, 0.14), (8.2, 0.05)], 0.9, 0.003),
        # Harpa: ataque suave, corpo quente.
        "harpa": ([(1, 1), (2, 0.42), (3, 0.16), (4, 0.06)], 1.5, 0.012),
        # Pad de sonho: quase senoidal, ataque lento.
        "pad": ([(1, 1), (2, 0.18)], 3.2, 0.5),
        "baixo": ([(1, 1), (2, 0.3)], 1.1, 0.01),
    }
    parciais, dec, ataque = perfis[perfil]
    x = np.arange(int(dur * SR)) / SR
    e = np.minimum(1.0, x / ataque) * np.exp(-x / dec)
    fim = min(len(e), int(0.015 * SR))
    e[-fim:] *= np.linspace(1, 0, fim) ** 1.5
    y = np.zeros_like(x)
    for mult, g in parciais:
        y += g * np.sin(2 * np.pi * freq(midi) * mult * x)
    return ganho * e * y / max(1.0, sum(g for _, g in parciais))


def montar(duracao, eventos):
    """Eventos (inicio, midi, dur, perfil, ganho, pan) -> estéreo com
    cauda dobrada sobre o início (loop sem clique)."""
    total = int(duracao * SR)
    mix = np.zeros((total + SR * 3, 2))
    for inicio, midi, dur, perfil, ganho, pan in eventos:
        som = nota(midi, dur, perfil, ganho)
        pos = int(inicio * SR)
        esquerda = math.sqrt((1 - pan) / 2)
        direita = math.sqrt((1 + pan) / 2)
        mix[pos:pos + len(som), 0] += som * esquerda
        mix[pos:pos + len(som), 1] += som * direita
    loop = mix[:total].copy()
    loop += mix[total:total + total] if len(mix) >= total * 2 else 0
    pico = np.max(np.abs(loop)) or 1
    return loop / pico * 0.82


def salvar(nome, amostras):
    tmp = f"/tmp/{nome}.wav"
    destino = os.path.join(RAIZ, "assets", "audio", f"{nome}.ogg")
    pcm = (np.clip(amostras, -1, 1) * 32767).astype(np.int16)
    with wave.open(tmp, "wb") as wav:
        wav.setnchannels(2)
        wav.setsampwidth(2)
        wav.setframerate(SR)
        wav.writeframes(pcm.tobytes())
    subprocess.run(
        ["ffmpeg", "-y", "-v", "error", "-i", tmp,
         "-c:a", "libvorbis", "-q:a", "4", destino],
        check=True,
    )
    print(nome, os.path.getsize(destino))


# Progressão sonhadora em Dó maior: C – Am – F – G (com 9as).
ACORDES = [
    (48, [60, 64, 67, 74]),   # C
    (45, [57, 60, 64, 71]),   # Am
    (41, [53, 57, 60, 67]),   # F
    (43, [55, 59, 62, 69]),   # G
]


def trilha(momento):
    rng = random.Random(sum(momento.encode()) * 7919)
    if momento == "escrita":
        bpm, compassos, densidade = 72, 8, 0.55
    elif momento == "votacao":
        bpm, compassos, densidade = 84, 8, 0.8
    elif momento == "revelacao":
        bpm, compassos, densidade = 76, 8, 0.7
    else:  # podio
        bpm, compassos, densidade = 96, 8, 1.0
    batida = 60 / bpm
    duracao = compassos * 4 * batida
    eventos = []
    for compasso in range(compassos):
        baixo, notas = ACORDES[compasso % len(ACORDES)]
        inicio = compasso * 4 * batida
        eventos.append((inicio, baixo, 4 * batida, "baixo", 0.34, 0))
        eventos.append((inicio, notas[0] - 12, 4 * batida, "pad", 0.16, -0.3))
        eventos.append((inicio, notas[2] - 12, 4 * batida, "pad", 0.13, 0.3))
        # Arpejo de caixa de música em colcheias.
        for passo in range(8):
            if rng.random() > densidade:
                continue
            midi = notas[(passo + compasso) % len(notas)] + 12
            eventos.append((
                inicio + passo * batida / 2, midi, batida * 1.6,
                "caixa", 0.3, rng.uniform(-0.55, 0.55),
            ))
        # Harpa marcando o compasso.
        if momento in ("revelacao", "podio"):
            for i, midi in enumerate(notas):
                eventos.append((
                    inicio + i * batida * 0.24, midi + 12, batida * 2,
                    "harpa", 0.2, -0.4 + i * 0.27,
                ))
        if momento == "votacao":
            # Pulso grave de suspense no tempo 3.
            eventos.append((inicio + 2 * batida, baixo - 12, batida, "baixo", 0.3, 0))
    if momento == "podio":
        # Fanfarra de caixa de música no último compasso.
        inicio = (compassos - 1) * 4 * batida
        for i, midi in enumerate([72, 76, 79, 84, 79, 84]):
            eventos.append((inicio + i * batida * 0.5, midi, batida * 2, "caixa", 0.4, 0))
    salvar(f"devaneio_{momento}", montar(duracao, eventos))


if __name__ == "__main__":
    capa()
    for momento in ("escrita", "votacao", "revelacao", "podio"):
        trilha(momento)
