#!/usr/bin/env python3
"""Recorta as folhas de retratos do GOLPE (5 base + 5 expansões),
compõe a capa e integra o fundo caverna da Turmora.

Fontes (imagens geradas, sem texto):
  ~/workspace/mansao-dos-segredos-apk/golpe-ia/...312395d1...webp
    ordem: Duque, Assassino, Capitão, Embaixador, Condessa
  ~/workspace/mansao-dos-segredos-apk/golpe-ia/...633b0065...webp
    ordem: Inquisidor, Especulador, Burocrata, Bobo da Corte, Socialista
  ~/workspace/mansao-dos-segredos-apk/golpe-ia/...ce04251b...webp
    fundo vertical caverna

Saídas: assets/images/golpe/papeis/<id>.webp, capa.webp,
assets/images/turmora/fundo-caverna.webp e os .b64 de
materialização (mesmo padrão do DEVANEIO/GOLPE: o conector de
entrega só sobe texto; o CI materializa os binários).
"""
import base64, os
from PIL import Image, ImageDraw, ImageFilter

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FONTE = os.path.expanduser("~/workspace/mansao-dos-segredos-apk/golpe-ia")
BASE = "media-generation-folha-de-retratos-para-cartas-0-312395d1-ac21-44a9-ac34-c8879463a55b.webp"
EXP = "media-generation-folha-de-retratos-para-cartas-0-633b0065-a8b9-4fd8-b945-36b769089c62.webp"
FUNDO = "media-generation-fundo-vertical-para-aplicativo-0-ce04251b-1641-4b01-bb5e-049c3629ab7d.webp"
PAPEIS_BASE = ["duque", "assassino", "capitao", "embaixador", "condessa"]
PAPEIS_EXP = ["inquisidor", "especulador", "burocrata", "bobo", "socialista"]

def salvar(img, destino, qualidade=82):
    os.makedirs(os.path.dirname(destino), exist_ok=True)
    img.save(destino, "WEBP", quality=qualidade, method=6)
    b64 = destino + ".b64"
    # .b64 mora em midia-b64/ ao lado, no padrão existente.
    pasta = os.path.join(os.path.dirname(destino), "midia-b64")
    if os.path.basename(os.path.dirname(destino)) == "papeis":
        pasta = os.path.join(os.path.dirname(os.path.dirname(destino)), "midia-b64")
    os.makedirs(pasta, exist_ok=True)
    dados = open(destino, "rb").read()
    texto = base64.b64encode(dados).decode()
    linhas = "\n".join(texto[i:i+76] for i in range(0, len(texto), 76))
    open(os.path.join(pasta, os.path.basename(destino) + ".b64"), "w").write(linhas + "\n")
    print(destino, img.size, len(dados))

def recortar(arquivo, nomes):
    folha = Image.open(os.path.join(FONTE, arquivo)).convert("RGB")
    w, h = folha.size
    retratos = {}
    for i, nome in enumerate(nomes):
        x0 = round(w * i / 5) + 5
        x1 = round(w * (i + 1) / 5) - 5
        retrato = folha.crop((x0, 0, x1, h)).resize((512, 1280), Image.LANCZOS)
        retratos[nome] = retrato
        salvar(retrato, os.path.join(RAIZ, "assets/images/golpe/papeis", nome + ".webp"))
    return retratos

def capa(retratos):
    W, H = 1200, 675
    img = Image.new("RGB", (W, H), (6, 24, 18))
    # Cinco retratos em leque suave sobre fundo esmeralda escuro.
    ordem = PAPEIS_BASE
    larg, alt = 300, 750
    for i, nome in enumerate(ordem):
        r = retratos[nome].resize((larg, alt), Image.LANCZOS)
        ang = (i - 2) * 4
        r = r.rotate(ang, resample=Image.BICUBIC, expand=True, fillcolor=(6, 24, 18))
        x = int(W * (0.5 + (i - 2) * 0.185) - r.width / 2)
        y = int(H * 0.56 - r.height / 2) + abs(i - 2) * 14
        sombra = Image.new("RGBA", r.size, (0, 0, 0, 0))
        ImageDraw.Draw(sombra).rounded_rectangle(
            [6, 6, r.width - 6, r.height - 6], 26, fill=(0, 0, 0, 190))
        img.paste(Image.alpha_composite(
            Image.new("RGBA", r.size, (0,0,0,0)),
            sombra.filter(ImageFilter.GaussianBlur(14))).convert("RGB"),
            (x + 8, y + 16), sombra.filter(ImageFilter.GaussianBlur(14)).split()[3])
        mascara = Image.new("L", r.size, 0)
        ImageDraw.Draw(mascara).rounded_rectangle([0, 0, r.width, r.height], 24, fill=255)
        img.paste(r, (x, y), mascara)
        d = ImageDraw.Draw(img)
        d.rounded_rectangle([x, y, x + r.width, y + r.height], 24,
                            outline=(217, 164, 65), width=5)
    # Vinheta inferior para o título da UI respirar.
    vin = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    vd = ImageDraw.Draw(vin)
    for yy in range(H):
        t = max(0.0, (yy / H - 0.55) / 0.45)
        vd.line([(0, yy), (W, yy)], fill=(3, 14, 10, int(215 * t)))
    img = Image.alpha_composite(img.convert("RGBA"), vin).convert("RGB")
    salvar(img, os.path.join(RAIZ, "assets/images/golpe/capa.webp"), 84)

def fundo():
    img = Image.open(os.path.join(FONTE, FUNDO)).convert("RGB")
    img = img.resize((768, 1536), Image.LANCZOS)
    salvar(img, os.path.join(RAIZ, "assets/images/turmora/fundo-caverna.webp"), 80)

if __name__ == "__main__":
    retratos = recortar(BASE, PAPEIS_BASE)
    recortar(EXP, PAPEIS_EXP)
    capa(retratos)
    fundo()
