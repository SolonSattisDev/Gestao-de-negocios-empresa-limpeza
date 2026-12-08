# Como a planilha de viabilidade foi projetada

## Objetivo
Avaliar se o negócio fictício "Brilho Limpeza" se sustenta financeiramente, e em que ponto ele passa a dar lucro.

## Tecnologia utilizada
- Microsoft Excel (.xlsx)
- Fórmulas nativas do Excel (SOMA, SE, MÍNIMO), sem macros ou complementos
- Toda a planilha é dinâmica: nenhum valor de resultado está "hardcoded", tudo é calculado a partir das premissas

## Estrutura das abas

### 1. Premissas
Reúne todos os valores de entrada do modelo (equipe, custos, preços, capacidade e ritmo de crescimento).
Células em azul sobre fundo amarelo são as únicas que devem ser editadas; o resto da planilha recalcula sozinho.

### 2. Custos e Preço
Calcula, a partir das Premissas:
- **Custo fixo mensal**: folha da equipe + transporte + equipamentos + marketing
- **Preço médio ponderado por cliente**: combina o preço do plano semanal e do quinzenal, conforme o mix de clientes
- **Margem de contribuição por cliente**: preço médio menos custo variável
- **Ponto de equilíbrio**: custo fixo dividido pela margem de contribuição — quantos clientes são necessários para o negócio não ter prejuízo
- **Viabilidade**: compara o ponto de equilíbrio com a capacidade máxima de atendimento

### 3. Fluxo de Caixa 12 meses
Projeta, mês a mês:
- Crescimento do número de clientes (começa em 3, cresce 2 por mês, até o limite da capacidade)
- Receita, custos variáveis e custos fixos
- Resultado do mês e fluxo de caixa acumulado

## Principais fórmulas
| Cálculo | Fórmula (lógica) |
|---|---|
| Custo fixo mensal | `=SOMA(folha; transporte; equipamentos; marketing)` |
| Preço médio ponderado | `=semanal×mix + quinzenal×(1-mix)` |
| Margem de contribuição | `=preço médio - custo variável` |
| Ponto de equilíbrio | `=custo fixo / margem de contribuição` |
| Viabilidade | `=SE(ponto de equilíbrio <= capacidade; "Sim"; "Não")` |
| Clientes por mês | `=MÍNIMO(clientes do mês anterior + novos clientes; capacidade máxima)` |
| Fluxo acumulado | `=acumulado do mês anterior + resultado do mês` |

## Como usar
1. Abra a aba **Premissas** e altere qualquer valor em azul (preço, salário, nº de equipes etc.).
2. As abas **Custos e Preço** e **Fluxo de Caixa 12 meses** recalculam automaticamente.
3. Veja no fim da aba Custos e Preço se o negócio está marcado como **"Sim"** (viável) ou **"Não"**.
4. Para testar cenários, basta mudar uma premissa de cada vez e observar o impacto no ponto de equilíbrio e no fluxo de caixa.

## Conclusão do modelo
Com 1 equipe, o negócio não era viável: o ponto de equilíbrio (≈16,4 clientes) superava a capacidade de atendimento (10 clientes).
Ao expandir para 2 equipes e reajustar os preços dos planos, o ponto de equilíbrio caiu para dentro da capacidade (18,65 de 20 clientes), e o negócio passa a ter resultado mensal positivo a partir do mês 9.
