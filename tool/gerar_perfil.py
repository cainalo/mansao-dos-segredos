#!/usr/bin/env python3
"""Trilhas do PERFIL (2026-12-25): jazz noir de investigação.

Tudo procedural e original, sem amostras: piano elétrico sintetizado,
baixo acústico caminhando e vassourinha de ruído filtrado, em Lá menor
com empréstimo modal. Loops fechados com cauda dobrada. OGG via ffmpeg.
As artes (capa e categorias) foram geradas por imagem e ficam em
assets/images/perfil/.

Rode com: python3 tool/gerar_perfil.py
"""

import math
import os
import random
import subprocess
import wave

import numpy as np

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SR = 44100


def freq(midi):
    return 440.0 * 2 ** ((midi - 69) / 12)


def nota(midi, dur, perfil="piano", ganho=0.5):
    perfis = {
        # Piano elétrico: fundamental forte, sino curto no ataque.
        "piano": ([(1, 1), (2, 0.45), (3, 0.18), (4.2, 0.08), (7, 0.03)], 1.1, 0.004),
        # Baixo acústico: corpo grave, decaimento curto.
        "baixo": ([(1, 1), (2, 0.35), (3, 0.1)], 0.55, 0.008),
        # Vibrafone de suspense.
        "vibra": ([(1, 1), (4, 0.22), (9.8, 0.05)], 2.2, 0.003),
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


def vassourinha(dur, ganho=0.12, rng=None):
    """Ruído curto filtrado por média móvel: o 'tss' da vassourinha."""
    rng = rng or random.Random(7)
    n = int(dur * SR)
    ruido = np.array([rng.uniform(-1, 1) for _ in range(n)])
    janela = 90
    filtrado = np.convolve(ruido, np.ones(janela) / janela, mode="same")
    e = np.minimum(1.0, np.arange(n) / (0.02 * SR)) * np.exp(-np.arange(n) / (0.09 * SR))
    return ganho * e * filtrado / (np.max(np.abs(filtrado)) or 1)


def montar(duracao, eventos, ruidos):
    total = int(duracao * SR)
    mix = np.zeros((total + SR * 3, 2))
    for inicio, midi, dur, perfil, ganho, pan in eventos:
        som = nota(midi, dur, perfil, ganho)
        pos = int(inicio * SR)
        esquerda = math.sqrt((1 - pan) / 2)
        direita = math.sqrt((1 + pan) / 2)
        mix[pos:pos + len(som), 0] += som * esquerda
        mix[pos:pos + len(som), 1] += som * direita
    for inicio, dur, ganho, pan in ruidos:
        som = vassourinha(dur, ganho, random.Random(int(inicio * 1000)))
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


# Am7 – D7 – Gmaj7 – Cmaj7 (ii–V–I–IV em Sol, clima de detetive).
ACORDES = [
    (45, [57, 60, 64, 67]),   # Am7
    (50, [54, 57, 60, 66]),   # D7
    (43, [55, 59, 62, 66]),   # Gmaj7
    (48, [55, 60, 64, 71]),   # Cmaj7
]


def trilha(momento):
    rng = random.Random(sum(momento.encode()) * 104729)
    if momento == "escrita":
        bpm, compassos, densidade = 84, 8, 0.45
    elif momento == "votacao":
        bpm, compassos, densidade = 96, 8, 0.7
    elif momento == "revelacao":
        bpm, compassos, densidade = 88, 8, 0.6
    else:  # podio
        bpm, compassos, densidade = 112, 8, 0.9
    batida = 60 / bpm
    duracao = compassos * 4 * batida
    eventos = []
    ruidos = []
    for compasso in range(compassos):
        baixo, notas = ACORDES[compasso % len(ACORDES)]
        inicio = compasso * 4 * batida
        # Baixo caminhando: fundamental, quinta, terça, cromática.
        caminho = [baixo, baixo + 7, baixo + 4, baixo + 11]
        for passo, midi in enumerate(caminho):
            eventos.append((inicio + passo * batida, midi, batida * 0.95,
                            "baixo", 0.4, 0))
        # Piano: acordes sincopados (tempos 1 e o 'e' do 3).
        for desloc in (0, 2.5 * batida):
            for i, midi in enumerate(notas):
                eventos.append((inicio + desloc + i * 0.012, midi + 12,
                                batida * 1.8, "piano", 0.17, -0.25 + i * 0.16))
        # Melodia esparsa de vibrafone/piano.
        for passo in range(8):
            if rng.random() > densidade:
                continue
            midi = notas[(passo * 2 + compasso) % len(notas)] + 24
            eventos.append((inicio + passo * batida / 2, midi, batida * 1.4,
                            "vibra" if momento != "podio" else "piano",
                            0.22, rng.uniform(-0.5, 0.5)))
        # Vassourinha nos tempos 2 e 4.
        for passo in (1, 3):
            ruidos.append((inicio + passo * batida, batida * 0.8, 0.1, 0.25))
        if momento == "votacao":
            # Pulso de tensão: nota grave repetida no último tempo.
            eventos.append((inicio + 3.5 * batida, baixo - 12, batida * 0.5,
                            "baixo", 0.35, 0))
    if momento == "podio":
        inicio = (compassos - 1) * 4 * batida
        for i, midi in enumerate([76, 79, 83, 88, 83, 88]):
            eventos.append((inicio + i * batida * 0.5, midi, batida * 2,
                            "piano", 0.36, 0))
    salvar(f"perfil_{momento}", montar(duracao, eventos, ruidos))


if __name__ == "__main__":
    for momento in ("escrita", "votacao", "revelacao", "podio"):
        trilha(momento)
