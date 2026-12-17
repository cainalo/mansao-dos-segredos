# Áudios do Turmora — síntese própria

Todos os sons desta pasta foram **sintetizados matematicamente pelo próprio
projeto**, sem nenhuma amostra, gravação ou material de terceiros. Há dois
scripts geradores (Python + numpy + ffmpeg):

- [`tool/gerar_sons.py`](../../tool/gerar_sons.py) — primeira geração:
  climas `ambiente_*` e a base dos efeitos (senoides com harmônicos, ruído
  branco filtrado por FFT, percussão sintetizada e reverb por convolução).
- [`tool/gerar_trilhas_turmora.py`](../../tool/gerar_trilhas_turmora.py) —
  segunda geração: a trilha própria da Turmora, uma trilha por fase do
  Complete a frase e os efeitos novos, com arranjo completo (progressão de
  acordes, baixo com groove, bateria sintetizada, Rhodes, pad de cordas,
  dedilhado, metais sintetizados, palmas/pandeirola), mixagem em buses com
  ducking leve, eco estéreo, EQ de presença e masterização com pico
  ≤ −1 dB. Ele também regrava seis efeitos antigos com mais camadas
  (mesmos nomes e durações).

Para regenerar tudo, rode nesta ordem (o segundo sobrescreve os efeitos
regravados com a versão mais rica):

```sh
python3 tool/gerar_sons.py
python3 tool/gerar_trilhas_turmora.py
```

Os loops são compostos em compassos fechados e a cauda (notas, eco e
reverb) é dobrada sobre o início do arquivo, então o loop fecha sem clique
nem corte. Formato: OGG Vorbis estéreo 44,1 kHz. Total da pasta:
**~2,56 MiB** (5 trilhas novas + 2 climas antigos + 15 efeitos).

Desde 2026-12-17 o app tem um jogo de cada vez, começando pelo **Complete a
frase**, e cada fase do programa tem trilha própria. Os loops dos jogos
removidos saíram desta pasta e os geradores não os recriam (as receitas
antigas seguem em `gerar_sons.py` como registro e no histórico do git).

## Trilhas novas (loops, `gerar_trilhas_turmora.py`)

| Arquivo | Duração | Tamanho | Tom / andamento | Clima / uso |
| --- | ---: | ---: | --- | --- |
| `turmora_home.ogg` | 25,3 s | 386 KB | Sol maior, 114 bpm, 12 compassos | Identidade da Turmora/home catálogo: motivo-assinatura de 4 notas (Ré–Si–Sol–Si) em marimba/glockenspiel respondido por metais, Rhodes, dedilhado, cordas e groove festivo com palmas (G–Em–C–D…) |
| `complete_frase_escrita.ogg` | 30,5 s | 472 KB | Ré menor, 126 bpm, 16 compassos | Escrita/criação da frase: funk de programa de TV, baixo em semicolcheias, stabs de Rhodes, ostinato de marimba, relógio de bloco de madeira e assobio brincalhão; tensão sobe nos 2 últimos compassos (Dm9–Bbmaj7–F–A7sus) |
| `complete_frase_votacao.ogg` | 19,2 s | 284 KB | Lá menor, 100 bpm, 8 compassos | Votação/suspense: pulso grave tipo coração, baixo ostinato, relógio que subdivide mais a cada 2 compassos, cordas Am–F–Dm–E e sino distante |
| `complete_frase_revelacao.ogg` | 22,2 s | 354 KB | Fá maior, 108 bpm, 10 compassos | Revelação de votos/pontos: arpejo ascendente de glockenspiel (expectativa), cordas quentes, swells de metais, palmas e brilhos de sino (F–C/E–Dm–Bb…) |
| `complete_frase_podio.ogg` | 22,5 s | 372 KB | Dó maior, 128 bpm, 12 compassos | Pódio/vitória: fanfarra de metais sobre groove de festa com palmas, pandeirola e chocalho, Rhodes estilo gospel e torcida sintetizada bem baixinha nas viradas (C–F–G–C…) |

## Climas antigos (loops, `gerar_sons.py`)

| Arquivo | Duração | Tamanho | Clima / uso |
| --- | ---: | ---: | --- |
| `ambiente_tema.ogg` | 17,1 s | 244 KB | Tema geral festivo leve (Dó maior, 112 bpm, marimba e palmas) — tela inicial e telas neutras |
| `ambiente_cartaz.ogg` | 15,5 s | 212 KB | Cartaz/auditório do Complete a frase (Sol maior, 124 bpm, dedilhado e assobio sobre groove de programa de TV) — o clima do programa, do lobby ao pódio |

## Efeitos

| Arquivo | Duração | Tamanho | Uso |
| --- | ---: | ---: | --- |
| `efeito_confronto.ogg` | 1,50 s | 29 KB | **Novo:** transição de confronto — dois whooshes se encaram (esq/dir), prato reverso e impacto central com stab de metais |
| `efeito_pontos.ogg` | 1,30 s | 22 KB | **Novo:** pontos subindo — contagem acelerada de tiques de glockenspiel/marimba fechando em acorde brilhante |
| `efeito_empate.ogg` | 1,70 s | 28 KB | **Novo:** empate — dois tons equilibrados, um de cada lado, que se encontram num acorde maior sereno (ninguém perdeu) |
| `efeito_vinheta.ogg` | 1,25 s | 21 KB | Abertura do programa e vinheta de quadro novo a cada rodada (varredura + arpejo ascendente) |
| `efeito_toque.ogg` | 0,28 s | 8 KB | Toque de botão/confirmação e leitura da regra do quadro *(regravado com mais camadas)* |
| `efeito_escrita.ogg` | 0,58 s | 11 KB | Rabisco de lápis no papel — abrir a escrita / começar a digitar |
| `efeito_envio.ogg` | 0,65 s | 12 KB | Whoosh + pop — resposta enviada (ou trocada) *(regravado)* |
| `efeito_voto.ogg` | 0,55 s | 12 KB | Clique de urna + confirmação — voto registrado (ou trocado) *(regravado)* |
| `efeito_acerto.ogg` | 0,95 s | 15 KB | Acerto/destaque da rodada (arpejo maior + sino) |
| `efeito_erro.ogg` | 0,75 s | 12 KB | Erro suave, sem buzina (duas notas descendentes) |
| `efeito_tensao.ogg` | 2,0 s | 23 KB | Suspense de votação/revelação (pulso grave crescente + acorde diminuto) |
| `efeito_revelacao.ogg` | 1,45 s | 27 KB | Rufada + ta-da curto — revelar autores e votos *(regravado)* |
| `efeito_contagem.ogg` | 1,85 s | 28 KB | Contagem final da escrita — tocar faltando ~1,8 s (três tiques + tom) *(regravado)* |
| `efeito_vitoria.ogg` | 2,0 s | 37 KB | Grande final, pódio e vitória (fanfarra, sinos e palmas) *(regravado)* |
| `efeito_derrota.ogg` | 1,6 s | 16 KB | Derrota suave, sem drama (descida menor gentil; ex.: o Robô venceu) |

## Como o app usa

`lib/services/sound_service.dart` (`ServicoDeSom.instancia`) toca o ambiente
em loop com fade entre climas, baixo por padrão para não atrapalhar a
conversa, e os efeitos por cima sem cortar a música (com ducking — a música
abaixa — nas vinhetas e revelações, como num programa de TV). Cada momento
do Complete a frase tem um cue próprio (`CueSonoroFrase`: abertura, quadro
novo, grande final, escrita, contagem, envio, votação, voto, suspense,
revelação, pódio etc.), ligável direto às fases do apresentador com
`tocarFase(...)`. As trilhas novas foram compostas para acompanhar esse
desenho: `turmora_home` na home/catálogo e uma trilha do Complete a frase
por fase (escrita, votação, revelação e pódio), com `efeito_confronto`,
`efeito_pontos` e `efeito_empate` nos momentos de mesmo nome. Volume, mudo,
música e efeitos persistem em `shared_preferences` e são ajustados no
controle de som (`lib/ui/sound_control.dart`). Som nunca derruba o jogo:
qualquer erro de áudio é capturado e ignorado.
