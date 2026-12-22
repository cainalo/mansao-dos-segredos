#!/usr/bin/env python3
"""Trilhas do GOLPE (2026-12-22): jazz noir de cofre, sintetizado.

Contrabaixo pizzicato andando, acordes de piano com sétimas e
frases curtas de vibrafone em Ré menor — clima de blefe em
palácio de vidro. Loops fechados com cauda dobrada, OGG via
ffmpeg. As imagens (capa e papéis) são geradas por IA à parte.

Rode com: python3 tool/gerar_golpe.py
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
        # Piano de bar: corpo quente, decaimento médio.
        "piano": ([(1, 1), (2, 0.5), (3, 0.22), (4.2, 0.08)], 1.1, 0.004),
        # Contrabaixo pizzicato: grave curto e redondo.
        "baixo": ([(1, 1), (2, 0.35), (3, 0.1)], 0.55, 0.006),
        # Vibrafone: sino suave com trêmulo leve.
        "vibra": ([(1, 1), (4.01, 0.25), (9.9, 0.06)], 1.8, 0.003),
        # Pad de fumaça: quase senoidal, ataque lento.
        "pad": ([(1, 1), (2, 0.15)], 3.4, 0.6),
    }
    parciais, dec, ataque = perfis[perfil]
    x = np.arange(int(dur * SR)) / SR
    e = np.minimum(1.0, x / ataque) * np.exp(-x / dec)
    if perfil == "vibra":
        e *= 0.85 + 0.15 * np.sin(2 * np.pi * 5.2 * x)
    fim = min(len(e), int(0.015 * SR))
    e[-fim:] *= np.linspace(1, 0, fim) ** 1.5
    y = np.zeros_like(x)
    for mult, g in parciais:
        y += g * np.sin(2 * np.pi * freq(midi) * mult * x)
    return ganho * e * y / max(1.0, sum(g for _, g in parciais))


def montar(duracao, eventos):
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


# ii–V–i em Ré menor com sétimas: Em7b5 – A7 – Dm9 – Gm9.
ACORDES = [
    (40, [52, 55, 58, 62]),   # Em7b5
    (45, [49, 52, 55, 61]),   # A7
    (38, [50, 53, 57, 64]),   # Dm9
    (43, [46, 50, 53, 57]),   # Gm9
]
# Linha do contrabaixo andando (fundamental, quinta, cromatismo).
ANDADA = [0, 7, 10, 11]


def trilha(momento):
    rng = random.Random(sum(momento.encode()) * 104729)
    if momento == "escrita":
        bpm, compassos, densidade = 92, 8, 0.45
    elif momento == "votacao":
        bpm, compassos, densidade = 104, 8, 0.65
    elif momento == "revelacao":
        bpm, compassos, densidade = 84, 8, 0.55
    else:  # podio
        bpm, compassos, densidade = 116, 8, 0.9
    batida = 60 / bpm
    duracao = compassos * 4 * batida
    eventos = []
    for compasso in range(compassos):
        baixo, notas = ACORDES[compasso % len(ACORDES)]
        inicio = compasso * 4 * batida
        # Contrabaixo andando em semínimas.
        for passo in range(4):
            eventos.append((
                inicio + passo * batida,
                baixo + ANDADA[(passo + compasso) % 4] - 2,
                batida * 0.95, "baixo", 0.42, 0,
            ))
        # Piano: acorde sincopado nos tempos 1 e 3,5.
        for desloc in (0, 2.5 * batida):
            for i, midi in enumerate(notas):
                eventos.append((
                    inicio + desloc + i * 0.012, midi, batida * 1.8,
                    "piano", 0.2, -0.35 + i * 0.2,
                ))
        eventos.append((inicio, notas[0] - 12, 4 * batida, "pad", 0.1, 0.25))
        # Vibrafone: frase curta e esparsa, como quem blefa.
        for passo in range(8):
            if rng.random() > densidade:
                continue
            midi = notas[(passo * 2 + compasso) % len(notas)] + 12
            eventos.append((
                inicio + passo * batida / 2, midi, batida * 1.7,
                "vibra", 0.26, rng.uniform(-0.5, 0.5),
            ))
        if momento == "votacao":
            # Pulso grave de tensão antes da janela fechar.
            eventos.append((inicio + 3.5 * batida, baixo - 14,
                            batida * 0.5, "baixo", 0.4, 0))
    if momento == "podio":
        # Fanfarra dourada no último compasso.
        inicio = (compassos - 1) * 4 * batida
        for i, midi in enumerate([74, 77, 81, 86, 81, 86, 89]):
            eventos.append((inicio + i * batida * 0.5, midi,
                            batida * 2, "vibra", 0.4, 0))
    salvar(f"golpe_{momento}", montar(duracao, eventos))


if __name__ == "__main__":
    for momento in ("escrita", "votacao", "revelacao", "podio"):
        trilha(momento)
