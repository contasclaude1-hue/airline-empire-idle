# Design — Airline Empire Idle

## Visão geral

Jogo idle/tycoon de companhia aérea em 3D isométrico. O jogador administra um aeroporto-hub, compra aeronaves, abre rotas e vê o aeroporto ganhar vida enquanto o lucro acumula — inclusive offline.

## Economia e progressão

### Moeda e receita

- Moeda única de jogo: **real (R$)**. Não há conversão para moeda real.
- Receita de um voo: `passageirosEmbarcados × preçoBasePorPassageiro × multiplicadorNivel`.
- Lucro por passageiro (base): `lucroPorPassageiroBase` (ver `data/balance.json`).
- Custo de um voo: `custoOperacaoPorVoo` da aeronave + `taxaPouso` do aeroporto de destino.
- Custo operacional contínuo: `custoOperacionalPorHora × horas` por hora de operação do aeroporto.

### Passageiros por hora

```text
passageirosPorHora = capacidadePassageirosDoAeroporto
    × (1 + 0,10 × (nivelTerminal − 1))
    × multiplicadorNivel ^ (nivel − 1)
```

O teto de passageiros por hora é a capacidade do aeroporto; upgrades de terminal e nível geral aumentam esse teto.

### Multiplicador de nível

Cada nível do aeroporto multiplica a receita por `multiplicadorNivel` (padrão 1,15):

```text
receitaNivel = receitaBase × 1,15 ^ (nivel − 1)
```

### Upgrades

- **Terminal**: +250 passageiros/hora de capacidade por nível. 5 níveis.
- **Pista**: desbloqueia categorias de aeronave e voos internacionais a partir do nível 2. 5 níveis.
- **Hangar**: +1 vaga de aeronave estacionada por nível (acima da base de 2). 5 níveis.
- Custos por nível em `data/balance.json` → `custosUpgrade` (terminal, pista, hangar).

### Aeronaves

- Melhoria por nível: **+10% de capacidade** e **+5% de velocidade**, até o nível 5.
- Custo da melhoria: 25% do `custoCompra` do modelo.
- Categorias e alcance: turboélice para rotas curtas nacionais; jato regional para rotas nacionais médias; jato médio para rotas longas nacionais e internacionais curtas; widebody para rotas internacionais longas.
- Consumo de combustível (`consumoCombustivel`, em L/100 km por passageiro) entra no custo operacional do voo: voos mais longos com aeronaves beberronas custam mais.

### Progresso offline

Ao reabrir o jogo, o jogador recebe os ganhos do tempo ausente:

```text
ganhoOffline = passageirosPorHora × horasAusente × eficienciaOffline × lucroPorPassageiroBase
horasAusente = min(horasReaisAusente, tetoOfflineHoras)   # teto padrão: 8 h
eficienciaOffline = 0,5  # 50% da eficiência online
```

### Prestígio

- Ao atingir o nível máximo do hub, o jogador pode prestigiar: zera dinheiro, frota e upgrades.
- Bônus permanente: `+bonusPrestigioPorNivel` (padrão 10%) de receita por nível de prestígio acumulado.
- Fórmula: `receitaFinal = receitaBase × (1 + 0,10 × niveisPrestigio)`.

### Missões e conquistas

- **Missões diárias**: 3 fixas por dia — 5 voos, 500 passageiros e R$ 10.000 faturados — com recompensa em dinheiro ao resgatar. O progresso zera à meia-noite.
- **Conquistas permanentes**: primeiro voo, 100 passageiros, primeiro voo internacional, 3 aeronaves e R$ 1.000.000 em caixa.

## Identidade visual 3D (original)

- **Terminal brasileiro**: fachada com curvas inspiradas na arquitetura moderna brasileira, telhado em tom terracota, vidros amplos e letreiro com o nome do aeroporto. Nada de copiar terminais de jogos existentes: a referência é o aeroporto regional brasileiro contemporâneo.
- **Pintura das aeronaves**: fuselagem branca com faixa **azul** e detalhe **laranja** na cauda; o logotipo é um sol nascente estilizado em laranja sobre azul. Cores distintas por categoria apenas em detalhes (ponta da asa e motores).
- **Passageiros diversos**: bonequinhos com tons de pele, idades, roupas e malas variadas, circulando pelo saguão e embarcando. A diversidade é parte da identidade visual, não um detalhe opcional.
- **Cenário**: pista com marcações em amarelo e branco, pátio com veículos de apoio (miniaturas), vegetação tropical ao redor do aeroporto e céu com nuvens baixas.
- **Paleta**: azul-céu (#2E86DE), laranja-sol (#F39C12), branco, cinza-claro para concreto e verde tropical para a vegetação.

## Câmera isométrica

- Câmera fixa em ângulo isométrico (rotação de 45° no eixo Y, elevação de aproximadamente 35°), olhando para o centro do aeroporto.
- Zoom por pinça (toque) ou roda do mouse, com limites mínimo e máximo para manter o aeroporto inteiro visível.
- Pan arrastando com o dedo ou botão direito do mouse, limitado aos limites do terreno.
- Sem rotação livre da câmera na versão inicial — o ângulo fixo mantém a legibilidade e o desempenho no celular.

## Ciclo dia/noite

- Um dia de jogo dura **10 minutos reais** (configurável em `balance.json` nas próximas versões).
- O sol gira ao redor da cena: luz quente ao amanhecer, luz branca ao meio-dia, tons alaranjados no pôr do sol.
- À noite, as luzes do terminal, da pista (balizas) e das aeronaves acendem; o movimento de passageiros diminui e a receita por hora cai 20% (voos noturnos pagam tarifa extra de 10% para compensar).
- O ciclo é puramente visual e de ritmo na versão 0.1; o efeito econômico entra a partir da 0.3.
