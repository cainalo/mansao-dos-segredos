# Áudios do Turmora — síntese própria

Todos os sons desta pasta foram **sintetizados matematicamente pelo próprio
projeto**, sem nenhuma amostra, gravação ou material de terceiros. O script
gerador é [`tool/gerar_sons.py`](../../tool/gerar_sons.py) (Python + numpy +
ffmpeg): senoides com harmônicos (marimba, piano, sino, cordas, trompa,
flauta, assobio), ruído branco filtrado por FFT (vento, lápis, palmas,
chocalho, crepitar de vinil), percussão sintetizada (bumbo de senoide com
queda de frequência, tambor grave, bloco de madeira) e reverb por convolução
com resposta ao impulso gerada. Para regenerar tudo:
`python3 tool/gerar_sons.py`.

Os loops ambientes são compostos em compassos fechados e a cauda do reverb é
dobrada sobre o início do arquivo, então o loop fecha sem clique nem corte.
Formato: OGG Vorbis estéreo 44,1 kHz. Total: **~0,65 MB** (2 climas +
12 efeitos).

Desde 2026-12-17 o app tem um jogo de cada vez, começando pelo **Complete a
frase**: ficaram só os climas **tema** e **cartaz** e os efeitos abaixo. Os
loops dos jogos removidos saíram desta pasta e o gerador não os recria (as
receitas antigas seguem no script como registro e no histórico do git).

## Música ambiente (loops)

| Arquivo | Duração | Tamanho | Clima / uso |
| --- | ---: | ---: | --- |
| `ambiente_tema.ogg` | 17,1 s | 244 KB | Tema geral festivo leve (Dó maior, 112 bpm, marimba e palmas) — tela inicial e telas neutras |
| `ambiente_cartaz.ogg` | 15,5 s | 212 KB | Cartaz/auditório do Complete a frase (Sol maior, 124 bpm, dedilhado e assobio sobre groove de programa de TV) — o clima do programa, do lobby ao pódio |

## Efeitos

| Arquivo | Duração | Tamanho | Uso |
| --- | ---: | ---: | --- |
| `efeito_vinheta.ogg` | 1,25 s | 21 KB | Abertura do programa e vinheta de quadro novo a cada rodada (varredura + arpejo ascendente) |
| `efeito_toque.ogg` | 0,28 s | 6 KB | Toque de botão/confirmação e leitura da regra do quadro |
| `efeito_escrita.ogg` | 0,58 s | 11 KB | **Novo:** rabisco de lápis no papel — abrir a escrita / começar a digitar |
| `efeito_envio.ogg` | 0,65 s | 11 KB | **Novo:** whoosh + pop — resposta enviada (ou trocada) |
| `efeito_voto.ogg` | 0,55 s | 8 KB | **Novo:** clique de urna + confirmação — voto registrado (ou trocado) |
| `efeito_acerto.ogg` | 0,95 s | 15 KB | Acerto/destaque da rodada (arpejo maior + sino) |
| `efeito_erro.ogg` | 0,75 s | 12 KB | Erro suave, sem buzina (duas notas descendentes) |
| `efeito_tensao.ogg` | 2,0 s | 23 KB | Suspense de votação/revelação (pulso grave crescente + acorde diminuto) |
| `efeito_revelacao.ogg` | 1,45 s | 18 KB | **Novo:** rufada + ta-da curto — revelar autores e votos |
| `efeito_contagem.ogg` | 1,85 s | 24 KB | Contagem final da escrita — tocar faltando ~1,8 s (três tiques + tom) |
| `efeito_vitoria.ogg` | 2,0 s | 30 KB | Grande final, pódio e vitória (fanfarra, sinos e palmas) |
| `efeito_derrota.ogg` | 1,6 s | 16 KB | Derrota suave, sem drama (descida menor gentil; ex.: o Robô venceu) |

Os quatro efeitos novos (`efeito_escrita`, `efeito_envio`, `efeito_voto` e
`efeito_revelacao`) seguem a mesma receita dos demais — ruído filtrado +
senoides com harmônicos, sem amostras — e estão incorporados ao
`tool/gerar_sons.py` (`efeito_escrita()`, `efeito_envio()`, `efeito_voto()`,
`efeito_revelacao()`), com as durações da tabela.

## Como o app usa

`lib/services/sound_service.dart` (`ServicoDeSom.instancia`) toca o ambiente
em loop com fade entre climas, baixo por padrão para não atrapalhar a
conversa, e os efeitos por cima sem cortar a música (com ducking — a música
abaixa — nas vinhetas e revelações, como num programa de TV). Cada momento
do Complete a frase tem um cue próprio (`CueSonoroFrase`: abertura, quadro
novo, grande final, escrita, contagem, envio, votação, voto, suspense,
revelação, pódio etc.), ligável direto às fases do apresentador com
`tocarFase(...)`. Volume, mudo, música e efeitos persistem em
`shared_preferences` e são ajustados no controle de som
(`lib/ui/sound_control.dart`). Som nunca derruba o jogo: qualquer erro de
áudio é capturado e ignorado.
