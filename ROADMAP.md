# Roadmap — Turmora

Direção atual: catálogo de jogos de festa em que **cada participante usa o próprio celular**. Uma pessoa cria a sala; os demais entram por QR/código na mesma rede Wi-Fi. O aparelho anfitrião mantém o estado autoritativo e cada celular recebe apenas a informação autorizada para aquele participante.

## Disponíveis no catálogo (25 jogos, conferido em 2026-12-17)

Multiplayer, cada um no seu celular via QR code: Cidade Dorme, Última
palavra da frase, Sintonia, Duelo de Pistas, Quiz em Equipe, Quiz Clássico,
Forca Cooperativa, Mímica Relâmpago, Stop da Turma, Desenho Relâmpago,
Telefone Desenhado, Infiltrado, Contagem Silenciosa, História em Cadeia,
Rastro Sombrio, Territórios, Mansão 13, Perfil Secreto, Império Urbano e
A Grande Expedição. Individuais/campanhas solo: Crônicas de Valedorn,
Memória, Dossiê Véspera, Linha de Ruptura e Conselho de Ferro. Todos com
guia visual "Como jogar" no pôster do catálogo (desde a 2.2.0).

O antigo jogo de investigação **A Mansão dos Segredos** está retirado do catálogo. Não criar novas telas ou fluxos para esse título.

## Programa de revisão jogo a jogo (auditoria de 2026-12-17)

Auditoria completa dos 25 jogos em `AUDITORIA_JOGOS.md` (notas por dimensão,
achados com evidência e refinamentos por jogo). Cada jogo será revisado no
pacote completo: regras/equilíbrio, tempos e anti-travamento, jogar de novo
na mesma sala, guia coerente com as regras reais, arte própria com
capa/cenas/vídeos e motion graphics nas fases. Ordem das ondas:

### Onda 1 — núcleo da festa (8 jogos)
- [ ] Cidade Dorme — mídia noite/dia/eliminação, cronômetros, todos os
      ladrões agindo na vítima, jogar de novo, guia corrigido (ladrões/
      guardião, vidente, caçador).
- [ ] Última palavra da frase — refinamentos finos (é o padrão de qualidade:
      único com vídeos/capa/fundo/motion completos).
- [ ] Stop da Turma — STOP só com respostas válidas, tempo máximo,
      categorias sorteáveis/temáticas, carimbo e mídia próprios.
- [ ] Mímica Relâmpago — relógio com pontos por velocidade, corrigir
      incentivo do ator, sinônimos/aceite, banco maior, palco com vídeos.
- [ ] Desenho Relâmpago — desenho e palpites em tempo real, relógio,
      corrigir incentivo do desenhista, banco maior, arte em aquarela.
- [ ] Quiz em Equipe + Quiz Clássico (juntos) — velocidade real com
      cronômetro, equipes equilibradas/escolhíveis, identidades visuais
      distintas, jogar de novo, auditório com vídeos e pódio.
- [ ] Infiltrado — banco de pares maior, cronômetros, revelação dramática,
      mídia noir, placar acumulado.

### Onda 2 — sociais e criativos (7 jogos)
- [ ] Telefone Desenhado — cadeias paralelas (todos jogando ao mesmo tempo),
      relógio por etapa, revelação animada, jogar de novo.
- [ ] Duelo de Pistas — corrigir incentivo da pista, banco maior, 2ª pista.
- [ ] Sintonia — banco grande embaralhado, modo dupla × grupo, revelação.
- [ ] Contagem Silenciosa — colisão justa, participação de todos, níveis.
- [ ] História em Cadeia — tema sorteado, relógio, leitura final encenada.
- [ ] Forca Cooperativa — série de palavras, dificuldades, arte própria.
- [ ] Perfil Secreto — imagens próprias embutidas (sair do Unsplash
      remoto), jogar de novo, mais cartas.

### Onda 3 — tabuleiro e estratégia (5 jogos)
- [ ] Rastro Sombrio — corrigir vazamento de identidade do fugitivo
      (prioridade, pode ser feito já na onda 1), bilhetes/transporte,
      jogar de novo, cidade noir com vídeos.
- [ ] Mansão 13 — grade de dedução tocável, arte da mansão, jogar de novo.
- [ ] Territórios — draft/sorteio inicial, combate com escolhas, ritmo
      mais curto, jogar de novo, mapa ilustrado.
- [ ] Império Urbano — bônus de grupo completo, leilão/trocas, dados
      animados, jogar de novo, arte urbana.
- [ ] A Grande Expedição — decisão coletiva de verdade, encontros
      sorteados, relíquias com efeito, jogar de novo, mapa animado.

### Onda 4 — individuais/campanhas (5 jogos)
- [ ] Crônicas de Valedorn — motor separado, escolhas com consequência,
      uso de XP/ouro, arte e vídeos de capítulo.
- [ ] Dossiê Véspera — novos casos, arte noir de dossiê.
- [ ] Linha de Ruptura — eventos sorteados, salvar partida, arte própria.
- [ ] Conselho de Ferro — conselheiros com retratos, crises sorteadas,
      corrigir guia (sem indicador "fé"), arte de corte.
- [ ] Memória — dificuldades, temas ilustrados, virada de carta em 3D.

### Transversais (em paralelo às ondas)
- [ ] Anti-travamento: timeout de fase e avanço forçado pelo anfitrião (e
      substituto automático onde fizer sentido) em todos os multiplayer —
      hoje quem desconecta trava 19 dos 20 jogos.
- [ ] "Jogar de novo" na mesma sala como contrato de todo adaptador (falta
      em 10 jogos).
- [ ] Placar geral da noite somando os jogos da turma e jogadores
      reaproveitáveis entre jogos.
- [ ] Catálogo com busca/filtro por nº de jogadores e duração; capas
      próprias por jogo (hoje vários pôsteres reaproveitam o mesmo desenho).
- [ ] Som e háptica padronizados (com opção de silenciar) e pódio/
      celebração comum.
- [ ] Utilitário único de normalização/sinônimos para palpites de texto.
- [ ] Testes com aparelhos reais: sala, QR de instalação, reconexão,
      abandono no meio da partida.

## Atualização pelo próprio aplicativo

- [x] Consultar a release oficial mais recente no GitHub ao abrir o catálogo.
- [x] Comparar versão e build instalados com os metadados da release.
- [x] Baixar o APK para o cache privado do aplicativo com progresso.
- [x] Abrir o instalador Android com URI segura de FileProvider.
- [x] Solicitar a permissão especial de instalação apenas quando o Android exigir.

## Novos jogos (depois das ondas de revisão)

Infiltrado, Contagem Silenciosa, História em Cadeia, Stop da Turma,
Telefone Desenhado, Sintonia e Quiz em Equipe já estão no catálogo (ver
lista acima) e entram no programa de revisão nas ondas 1–2 — não são mais
protótipos fora do catálogo.

Critérios para aprovar um novo jogo: regras que cabem numa explicação curta, pouco tempo parado, decisões simultâneas quando possível, visão privada por participante quando necessário, motor testável e identidade visual própria. Fora do catálogo por direção do Cainã: Eu nunca, Verdade ou desafio e clichês meio adultos.

## Plataforma e multiplayer

- [x] Marca geral Turmora separada da identidade visual de cada jogo.
- [x] Catálogo como tela inicial da aplicação.
- [x] QR de instalação `/install` e QR de entrada `/join` separados.
- [x] Página `/install` servida pelo celular anfitrião na rede local.
- [x] APK de instalação offline embutido no build final.
- [x] Adaptador multiplayer para Cidade Dorme.
- [x] Adaptador multiplayer para Última palavra da frase (identificador interno legado preservado).
- [x] Adaptadores de Sintonia e Duelo de Pistas para exatamente dois celulares, com testes de privacidade e fluxo de rodada.
- [x] Protótipos de adaptadores e telas para Infiltrado, Contagem Silenciosa e História em Cadeia.
- [ ] Testes de integração de todos os novos jogos com quatro ou mais aparelhos.
- [ ] Testar reconexão, desconexão e retomada de partida em todos os jogos.
- [ ] Validar instalação local pelo QR numa rede doméstica real.
- [ ] Corrigir assinatura Android para keystore permanente e idêntica em todas as releases.
- [ ] Testar instalação da atualização pelo app em dispositivos Android com diferentes versões do sistema.

Cada jogo deve manter sua direção artística própria. A interface da plataforma usa índigo, roxo, amarelo, azul, coral e menta; cada experiência pode ter paleta e linguagem independentes.

## Frentes do retorno do Cainã (2026-12-17)

- Redesenho da apresentação dos jogos individuais: uma decisão por vez, cena ilustrada em destaque, texto curto, escolhas em cards grandes, progresso claro, detalhes em camadas sob demanda; complexidade das mecânicas mantida.
- RPG Crônicas de Valedorn rico: arco narrativo, personagens, lugares, escolhas com consequências duradouras, cenas ilustradas por capítulo e progressão sentida na história.
- Trilha sonora e efeitos por jogo: clima sonoro próprio, música ambiente, efeitos de ação/vitória/tensão/transição, volume e mudo, produção sintetizada leve.
- Apresentador estilo programa de TV: personagem apresentador, vinhetas, chamadas de fase, ensino no momento certo, suspense, celebração e placar de auditório, cada jogo no seu estilo e sem travar o fluxo.
