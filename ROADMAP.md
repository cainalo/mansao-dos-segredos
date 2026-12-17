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

## Próximas frentes (direção do Cainã, 2026-12-17)

- [ ] Vídeos de transição, cenas e imagens em todos os jogos, cada um no
      seu estilo (hoje só Última palavra tem vídeos no catálogo).
- [ ] Motion graphics nas fases dos jogos (revelações, contagens, pódios).
- [ ] Placar geral da noite somando os jogos da turma.
- [ ] Testes com aparelhos reais: sala, QR de instalação, reconexão.

## Atualização pelo próprio aplicativo

- [x] Consultar a release oficial mais recente no GitHub ao abrir o catálogo.
- [x] Comparar versão e build instalados com os metadados da release.
- [x] Baixar o APK para o cache privado do aplicativo com progresso.
- [x] Abrir o instalador Android com URI segura de FileProvider.
- [x] Solicitar a permissão especial de instalação apenas quando o Android exigir.

## Em desenvolvimento — ainda não publicar no catálogo

1. **Infiltrado** — semi-colaborativo, com palavras secretas próximas, pistas, blefe, votação e uma chance final do infiltrado.
2. **Contagem Silenciosa** — cooperativo: o grupo tenta alcançar uma contagem-alvo sem combinar a ordem e sem repetir consecutivamente a pessoa que enviou o número anterior.
3. **História em Cadeia** — colaborativo: todos escrevem trechos numa ordem circular e formam uma história coletiva.

Esses três protótipos têm adaptadores de sala e interfaces iniciais. Antes de disponibilizar: completar testes automatizados, validar reconexão e abandono, definir tempos/limites de rodada, revisar o equilíbrio e testar partidas com vários aparelhos.

## Próximos jogos para pesquisa e implementação

- **Stop** — competitivo, resposta simultânea por categorias e letra.
- **Desenho em cadeia** — cooperativo/semi-cooperativo, alternância entre desenho e interpretação.
- **Sintonize** — cooperativo ou equipes, com pista para localizar um alvo secreto numa escala.
- **Quiz em equipes** — semi-colaborativo, perguntas privadas, discussão em equipe e resultado coletivo.

Critérios para aprovar um novo jogo: regras que cabem numa explicação curta, pouco tempo parado, decisões simultâneas quando possível, visão privada por participante quando necessário, motor testável e identidade visual própria.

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
