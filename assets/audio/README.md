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
Formato: OGG Vorbis estéreo 44,1 kHz. Total: **~1,8 MB**.

## Música ambiente (loops)

| Arquivo | Duração | Tamanho | Clima / jogos |
| --- | ---: | ---: | --- |
| `ambiente_tema.ogg` | 17,1 s | 243 KB | Tema geral festivo leve (Dó maior, 112 bpm, marimba e palmas) — catálogo |
| `ambiente_misterio.ogg` | 24,0 s | 184 KB | Mistério/noite (Ré menor, 60 bpm, pad escuro, sino distante, vento) — Cidade Dorme, Infiltrado, Mansão 13, Rastro Sombrio, Dossiê Véspera, Duelo de Pistas, Perfil Secreto |
| `ambiente_auditorio.ogg` | 16,0 s | 233 KB | Auditório (Lá menor, 120 bpm, groove leve e brilho) — Quiz Clássico, Quiz em Equipe |
| `ambiente_palco.ogg` | 21,8 s | 184 KB | Palco de teatro (132 bpm, piano saltitante "oom-pah") — Mímica Relâmpago |
| `ambiente_papel.ogg` | 18,9 s | 248 KB | Papel/desenho (Fá maior, 76 bpm, piano macio, rabisco de lápis, vinil) — Stop da Turma, Desenho Relâmpago, Telefone Desenhado, Forca Cooperativa |
| `ambiente_cartaz.ogg` | 15,5 s | 211 KB | Cartaz divertido (Sol maior, 124 bpm, dedilhado e assobio) — Última palavra da frase |
| `ambiente_aventura.ogg` | 20,9 s | 194 KB | Aventura/épico leve (Ré, 92 bpm, cordas, trompa, tambor grave) — Crônicas de Valedorn, A Grande Expedição, Territórios, Império Urbano, Conselho de Ferro, Linha de Ruptura |
| `ambiente_cooperativo.ogg` | 28,2 s | 190 KB | Cooperativo calmo (Dó maior, 68 bpm, piano, pad e sinos) — Sintonia, Contagem Silenciosa, História em Cadeia, Memória |

## Efeitos

| Arquivo | Duração | Tamanho | Uso |
| --- | ---: | ---: | --- |
| `efeito_vinheta.ogg` | 1,25 s | 21 KB | Transição ao abrir jogo/fase (varredura + arpejo ascendente) |
| `efeito_toque.ogg` | 0,28 s | 5 KB | Toque de botão/confirmação |
| `efeito_acerto.ogg` | 0,95 s | 14 KB | Acerto (arpejo maior + sino) |
| `efeito_erro.ogg` | 0,75 s | 12 KB | Erro suave, sem buzina (duas notas descendentes) |
| `efeito_tensao.ogg` | 2,0 s | 22 KB | Votação/revelação (pulso grave crescente + acorde diminuto) |
| `efeito_contagem.ogg` | 1,85 s | 23 KB | Contagem final — tocar faltando ~1,8 s (três tiques + tom) |
| `efeito_vitoria.ogg` | 2,0 s | 29 KB | Vitória (fanfarra, sinos e palmas) |
| `efeito_derrota.ogg` | 1,6 s | 15 KB | Derrota suave (descida menor gentil) |

## Como o app usa

`lib/services/sound_service.dart` (`ServicoDeSom.instancia`) toca o ambiente
em loop com fade entre climas, baixo por padrão para não atrapalhar a
conversa, e os efeitos por cima sem cortar a música. Volume, mudo e o
liga/desliga da música persistem em `shared_preferences` e são ajustados no
botão de som do catálogo (`lib/ui/sound_control.dart`).
