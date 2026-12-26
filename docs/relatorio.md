# Relatório: GAS completo no PC (22/12/2026)

## O que existe agora

**Personagens**
- Agentes 1 a 5 com corpo, número, arma e animações próprias. O corpo é o mesmo que você aprovou; mudam número, capa e equipamento.
- Recarga, esquiva, queda, socorro e clarão do tiro animados.
- 14 corpos da Tripo no lugar dos cubos: 6 mutantes, 2 capangas, 3 vilões e 3 heróis.
- Dois papéis novos: Suporte (protege e refaz mutantes) e Espreitador (quase invisível).

**Missões**
- Três mapas de três andares: bunker, laboratório e metrô, com salas sorteadas, portas, pistas, loja e chefe.
- Módulos de equipe: lasers, cofre com bomba, atmosfera tóxica e outros.
- Contratempos: alagamento, desabamento, apagão, gás tóxico, alarme e sala trancada.
- Vilão final, heróis chamados pelo 3, reféns e kill cams.

**Evolução**
- Graus de F a A, dinheiro, equipamentos, 15 caminhos de habilidade e 4 atributos de treino.
- Gás com 8 poderes e 3 corpos.

**Jogar junto**
- Até 5 na mesma tela, com controles.
- Até 5 online, por código de sala.
- Marcadores rápidos para apontar lugar, alvo e perigo.

**Apresentação**
- Clube com clientes, bar e banda.
- Sons em camadas, música que muda com o perigo, menu e opções.
- Sua vida numa barra no canto. Ninguém tem barra em cima da cabeça.

## O que foi conferido

- 306 testes automáticos passam.
- Um robô jogou 18 missões inteiras na última rodada, sem travar em nenhuma.
- Vitórias do robô: 3 de 6 no F, 2 de 6 no D e 1 de 6 no B.
- Online nesta máquina: 5.400 quadros no metrô, sem nenhuma diferença entre as pontas.
- Desempenho no metrô: quase sempre abaixo de 4 ms por quadro; a meta é 16,7. Houve uma travada isolada de 0,9 s na primeira corrida, sem causa confirmada.

## O que ninguém conferiu ainda

- Jogar de verdade, com uma pessoa. O equilíbrio foi medido só com o robô.
- Os sons e a música. Medi volume e duração, mas não consigo ouvir.
- Online entre duas casas. Só testei nesta máquina.
- Celular. Você pediu para pular.

## Créditos da Tripo

- 14 modelos e 14 esqueletos: cerca de 770 créditos pela tabela (35 e 20 cada), mais as texturas, que não têm preço informado.
- Nenhum crédito foi comprado. O saldo real só aparece no site.
- Todos os modelos precisam estar como privados no site.

## Diferenças em relação ao GDD

- **Online:** todas as máquinas jogam a mesma partida ao mesmo tempo, em vez de só a do dono da sala calcular tudo. Assim, tudo que existe no jogo funciona online.
- **Números:** os cinco estão livres desde o começo. O GDD fala em desbloquear, mas também dá a equipe inteira ao jogador solo.
- **Item de emergência do herói:** não feito, como o próprio GDD manda.

## O que depende de você

1. **Jogo pronto para abrir:** feito, em `build/windows/GAS.exe` (arquivo único, sem instalação). O aviso de licença do Godot está em Menu > Créditos.
2. **Online pela internet:** depende de o roteador de quem abre a sala aceitar. Se não aceitar, é preciso um serviço de retransmissão, pago ou limitado.
3. **Voz no co-op:** está em aberto no GDD.
4. **Números:** livres desde o começo ou desbloqueados aos poucos.

## Revisão contra o GDD (22/12/2026)

- 6 correções e 8 acréscimos, todos feitos: [levantamento.md](levantamento.md). O que mudou em cada um: [ajustes.md](ajustes.md).
- Falta conferir com gente: a vibração num controle de verdade, e se o frasco do 5 está forte ou fraco.
- A animação do 5 curando, do 3 chamando e do 1 mandando foi feita por código em 24/12/2026.

## Loja, kill cam e Meteoro (24/12/2026)

- Loja com tela própria e barman, kill cams com ossos e entranhas, e o Meteoro que vem da órbita e cai no mapa inteiro: [ajustes.md](ajustes.md).
- 352 testes passam, e o online desta máquina bate nas duas pontas, inclusive na queda do Meteoro.
- Falta conferir com gente: os quatro sons novos e o online entre duas casas.
- `build/windows/GAS.exe` foi exportado de novo em 24/12/2026. O de 22/12 estava sem mutantes nas salas comuns: não use a versão antiga.

## Balcão, letras, mortes e arte nova (24/12/2026)

- Barman no mapa com estoque sorteado, fonte própria, mortes atuadas, e o visual em preto, cinza, roxo e vermelho com imagens do gerador do Codex: [ajustes.md](ajustes.md).
- 374 testes passam. Cinco missões do robô, em três mapas, terminaram sem travar.
- `build/windows/GAS.exe` foi exportado de novo, já com tudo isso.
- Falta conferir com gente: o ritmo das mortes, os preços da loja, os sons e o online entre duas casas.

## Luta com finalização e efeitos desenhados (24/12/2026, madrugada)

- Mutante cai antes de morrer e o jogador o finaliza com o botão de Golpe; mutante também finaliza agente caído. No máximo 3 mutantes comuns atacam ao mesmo tempo, os aliados ajudam menos, e ficar parado não vence mais. Efeitos de combate em tinta, no lugar das formas de protótipo: [ajustes.md](ajustes.md).
- 422 de 423 testes passam (o outro é antigo e não verifica nada), e o check completo passou. 16 partidas do robô terminaram sem travar.
- O online desta máquina bate nas duas pontas, em dois mapas, com quedas, finalizações e agentes perdidos no meio. A versão subiu para `gas-5`: quem tem a antiga não entra na mesma sala.
- `build/windows/GAS.exe` foi exportado de novo em 24/12/2026, às 16h50, já com tudo isso. Os dados de dentro dele são iguais aos do projeto, e o robô jogou o andar 1 com eles: mesma partida.
- Falta conferir com gente: se a luta ficou boa de jogar, o ritmo da finalização e se perder um agente assim está justo. O robô mede quem vence, não se é divertido.
- Continuam em bloco, para a parte do acabamento: escudo do Brutamontes, cartão-chave, couraça do vilão e moeda.
