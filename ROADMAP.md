# Roadmap — Turmora

Direção atual (Cainã, 2026-12-17): **um jogo de cada vez**. O catálogo
de 25 jogos foi excluído e o app foca no **Complete a frase**, que
define o padrão de qualidade. Novos jogos só entram um por vez, depois
da aprovação do Cainã — nada de catálogo, "em breve" ou lista de jogos
removidos na superfície do app. O histórico do git preserva o removido;
a auditoria dos 25 jogos fica registrada em `AUDITORIA_JOGOS.md`,
`BALANCEAMENTO.md` e `GUIAS_REVISAO.md`.

Cada participante usa o próprio celular: uma pessoa cria a sala, os
demais entram por QR/código na mesma rede Wi-Fi. O aparelho anfitrião
mantém o estado autoritativo e cada celular recebe apenas a informação
autorizada para aquele participante.

## Agora: Complete a frase (3.4.0+27)

- [x] **Feedback visual + frases da turma (3.4.0)**: partida em
      tela inteira e muito mais simples (sem moldura/card externo,
      sem cardzinhos de etapas/confronto/apresentação nem selo no
      topo, no máximo numerinho discreto), transição de tela
      inteira "Confronto N" entre votações (só sai no toque,
      relógio pausado), revelação de votos com avatar+nome de cada
      votante junto da resposta escolhida (sem lista "fulano votou
      em ciclano"), card da home menor e limpo (imagem ocupando o
      card, só nome + quantidade de jogadores + botão como jogar) e
      frases criadas pelos jogadores antes da partida (opcional,
      sempre usadas na partida, autor não responde a própria,
      guardadas no banco local para partidas futuras).
- [x] **Feedback do teste real (3.3.0)**: sem apresentador (uma
      única tela de explicação por rodada, sem balão na partida),
      escrita livre entre as duas frases com botão de resposta
      pronta (metade dos pontos), respostas de bots/prontas
      específicas para cada frase, votação cinematográfica
      confronto por confronto (frase → respostas com autores →
      voto → quem votou em quem → pontos) e home como catálogo da
      Turmora, com as ações dentro de cada jogo.

- [x] **Um contra um (3.2.0)**: cada jogador responde 2 frases
      secretas por rodada, cada frase tem exatamente 2 autores,
      confrontos revelados só na votação um contra um, pontos por
      voto + bônus de vitória (empate divide), rodada tripla de
      3 itens (3ª rodada e final) e banco novo de 889 frases, com
      163 citando o nome de quem está jogando.

- [x] **Jogar sozinho (simulado)**: partida completa contra bots com
      personalidade, sem Wi-Fi, com histórico anti-reprise (3.1.0).
- [x] Único jogo do app; home é o catálogo da Turmora e as ações
      (criar partida, jogar sozinho, entrar, como jogar) ficam
      dentro da tela do jogo.
- [x] Sala por QR code, página própria de instalação servida pelo
      anfitrião, lobby com prontidão e reconexão com token.
- [x] Plataforma enxugada: despachante genérico removido, `Room` exige
      um `GameAdapter` (contrato limpo para o próximo jogo aprovado).
- [ ] Aprofundar o jogo até o padrão: regras/equilíbrio, tempos e
      anti-travamento (quem desconecta não trava a partida), jogar de
      novo na mesma sala, guia coerente com as regras reais.
- [ ] **Muito divertido**: frases engraçadas e polêmicas leves (sem
      ofensa) em banco grande por categoria, sorteio sem repetição na
      partida; **climas/modos** escolhidos pelo anfitrião — família
      (leve, todas as idades), polêmico (opiniões leves para debater e
      rir) e misto.
- [ ] **Cada rodada um quadro/desafio diferente**: partida como
      programa de TV, quadros com regra própria em uma frase, em ordem
      crescente de diversão, quadro final em dobro e pódio com
      celebração.
- [x] ~~Apresentador guiando por etapas~~ — removido a pedido do
      Cainã (2026-12-17): uma tela de explicação por rodada e a
      partida limpa, sem balão.
- [ ] **Cinematográfico**: cenas por fase, luz de palco/auditório,
      parallax/profundidade, vídeos de transição e motion graphics nas
      fases (escrita, votação, resultados, pódio), sempre puláveis.
- [x] Som completo em todas as fases (3.5.0): canal de mídia no
      Android (não toque), trilha própria do app e de cada jogo por
      momento (escrita, votação, revelação, pódio), efeito próprio
      por evento, ducking, crossfade, pausa em segundo plano,
      volume e mudo persistentes.
- [ ] **Personalização do jogador**: nome e identidade própria
      (avatar/cor/personagem) visíveis no lobby, na revelação, no
      placar e no pódio; preferências persistem no aparelho.
- [ ] **Configurações do anfitrião**: clima da noite, número de
      rodadas, tempos de escrita/votação e ajustes da partida, com
      padrões bons para começar sem configurar nada.
- [ ] Testes com aparelhos reais: sala, QR de instalação, reconexão,
      abandono no meio da partida, roteador com isolamento de clientes
      (saída: hotspot do anfitrião).

## Plataforma

- [x] Marca geral Turmora, identidade moderna com motion compartilhado.
- [x] QR de instalação `/install` e QR de entrada `/join` separados;
      página `/install` e APK `/download` servidos pelo anfitrião na
      rede local, sem internet nem domínio público.
- [x] Atualização dentro do app: consulta a release oficial, baixa o
      APK com progresso e abre o instalador do Android.
- [ ] Corrigir assinatura Android para keystore permanente e idêntica
      em todas as releases (applicationId e assinatura estáveis).
- [ ] Validar instalação local pelo QR numa rede doméstica real.
- [ ] Testar instalação da atualização pelo app em dispositivos
      Android com diferentes versões do sistema.

## Próximos jogos (só após aprovação do Cainã)

Um de cada vez, no mesmo padrão do Complete a frase: regras que cabem
numa explicação curta, pouco tempo parado, decisões simultâneas quando
possível, visão privada por participante, motor testável, direção
artística própria com imagens/vídeos/motion, som e apresentador no
estilo do jogo, guia "Como jogar" coerente com as regras reais e
"jogar de novo" na mesma sala. Fora por direção do Cainã: Eu nunca,
Verdade ou desafio e clichês meio adultos.

Ideias antigas (Stop, desenho, impostor, quiz etc.) não são fila: o
próximo jogo é escolhido e aprovado pelo Cainã quando o Complete a
frase estiver redondo.
