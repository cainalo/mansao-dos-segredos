#!/usr/bin/env python3
"""Materializa as 192 cartas geradas do DEVANEIO.

As imagens finais são WebP binários. Para o repositório continuar
transportável pela integração usada nas entregas, a fonte versionada
fica em ``assets/images/devaneio/cartas-b64/*.webp.b64`` e este script
decodifica os arquivos para ``assets/images/devaneio/cartas/`` antes
dos testes e do build. Rode na raiz do projeto:

    python3 tool/materializar_cartas_devaneio.py
"""

from __future__ import annotations

import base64
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / "assets" / "images" / "devaneio" / "cartas-b64"
TARGET = ROOT / "assets" / "images" / "devaneio" / "cartas"


def main() -> None:
    sources = sorted(
        SOURCE.glob("carta-*.webp.b64"),
        key=lambda s: int(s.name.split("-")[1].split(".")[0]),
    )
    if len(sources) != 192:
        raise SystemExit(f"Esperava 192 cartas em base64, encontrei {len(sources)}")

    TARGET.mkdir(parents=True, exist_ok=True)
    total = 0
    for index, source in enumerate(sources):
        expected = f"carta-{index:02}.webp.b64"
        if source.name != expected:
            raise SystemExit(f"Carta fora de ordem: {source.name}, esperava {expected}")
        data = base64.b64decode(source.read_text(), validate=False)
        if not data.startswith(b"RIFF") or data[8:12] != b"WEBP":
            raise SystemExit(f"Arquivo inválido: {source}")
        target = TARGET / f"carta-{index:02}.webp"
        target.write_bytes(data)
        total += len(data)

    print(f"192 cartas DEVANEIO materializadas ({total} bytes)")


if __name__ == "__main__":
    main()
