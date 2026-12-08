
/*
===============================================================================
 PROJETO: BRILHO LIMPEZA
 MODULO: CONSULTAS GERENCIAIS
 ARQUIVO: queries.sql
 SGBD: Microsoft SQL Server (T-SQL)

 DESCRICAO:
 Conjunto de consultas SQL destinadas a analise financeira,
 comercial e operacional da empresa ficticia Brilho Limpeza.

 CONSULTAS:
 01. Faturamento mensal
 02. Clientes com contratos ativos por mes
 03. Ticket medio por cliente pagante
 04. Faturamento por plano
 05. Desempenho financeiro por equipe
 06. Tempo de permanencia dos clientes
 07. Proporcao historica de contratos encerrados
 08. Receita de servicos avulsos por categoria
 09. Identificacao de pagamentos realizados com atraso
 10. Ranking dos cinco principais clientes

 TECNOLOGIA: Microsoft SQL Server
 BANCO DE DADOS: BrilhoLimpeza

===============================================================================
*/

USE BrilhoLimpeza;
GO


/* ============================================================================
   01. FATURAMENTO MENSAL
   ----------------------------------------------------------------------------
   OBJETIVO:
   Consolidar as receitas registradas provenientes de contratos recorrentes
   e servicos avulsos, permitindo acompanhar o desempenho mensal da empresa.

   LOGICA:
   - UNION ALL combina as duas fontes de receita.
   - DATEFROMPARTS padroniza as datas para o primeiro dia de cada mes.
   - SUM calcula o faturamento registrado no periodo.
   - GROUP BY consolida os valores por competencia mensal.

   OBSERVACAO:
   Pagamentos utiliza o mes de referencia, enquanto ServicosAvulsos
   utiliza a data de execucao do servico.
   Os valores combinados nao representam necessariamente recebimentos
   efetivos de caixa.
   ============================================================================ */

SELECT
    receitas.mes_referencia,
    SUM(receitas.valor) AS faturamento_mensal

FROM (
    -- Receita registrada em pagamentos de contratos
    SELECT
        DATEFROMPARTS(
            YEAR(mes_referencia),
            MONTH(mes_referencia),
            1
        ) AS mes_referencia,
        valor_pago AS valor

    FROM dbo.Pagamentos

    UNION ALL

    -- Valores registrados em servicos avulsos
    SELECT
        DATEFROMPARTS(
            YEAR(data_servico),
            MONTH(data_servico),
            1
        ),
        valor

    FROM dbo.ServicosAvulsos

) AS receitas

GROUP BY receitas.mes_referencia

ORDER BY receitas.mes_referencia;
GO


/* ============================================================================
   02. CLIENTES COM CONTRATOS ATIVOS POR MES
   ----------------------------------------------------------------------------
   OBJETIVO:
   Identificar a quantidade de clientes que possuíam contratos vigentes
   durante cada mes analisado.

   LOGICA:
   - Identifica os meses existentes na tabela Pagamentos.
   - Verifica a vigencia dos contratos durante cada mes.
   - COUNT DISTINCT evita contar o mesmo cliente mais de uma vez.

   CRITERIO:
   Um contrato e considerado vigente quando:
   - Sua data de inicio ocorre ate o ultimo dia do mes.
   - Sua data de encerramento e nula ou ocorre no mes ou depois.

   OBSERVACAO:
   A consulta contabiliza clientes distintos, nao quantidade de contratos.
   Meses sem registros em Pagamentos nao serao apresentados.
   ============================================================================ */

WITH MesesReferencia AS (
    SELECT DISTINCT
        DATEFROMPARTS(
            YEAR(mes_referencia),
            MONTH(mes_referencia),
            1
        ) AS mes_ref

    FROM dbo.Pagamentos
)

SELECT
    m.mes_ref AS mes_referencia,
    COUNT(DISTINCT c.id_cliente) AS clientes_ativos

FROM MesesReferencia m

JOIN dbo.Contratos c
    ON c.data_inicio <= EOMONTH(m.mes_ref)
    AND (
        c.data_fim IS NULL
        OR c.data_fim >= m.mes_ref
    )

GROUP BY m.mes_ref

ORDER BY m.mes_ref;
GO


/* ============================================================================
   03. TICKET MEDIO POR CLIENTE PAGANTE
   ----------------------------------------------------------------------------
   OBJETIVO:
   Calcular o valor medio pago por cliente no ultimo mes de referencia
   registrado na tabela Pagamentos.

   LOGICA:
   - MAX identifica a ultima competencia disponivel.
   - SUM consolida os pagamentos por cliente.
   - AVG calcula a media dos valores individuais.

   INDICADOR:
   Valor medio recebido por cliente pagante no ultimo periodo registrado.

   OBSERVACAO:
   Clientes sem pagamentos registrados no periodo nao participam da media.
   ============================================================================ */

WITH UltimoMes AS (
    SELECT
        MAX(mes_referencia) AS mes_ref

    FROM dbo.Pagamentos
),

TotalPorCliente AS (
    SELECT
        c.id_cliente,
        SUM(pg.valor_pago) AS total_pago

    FROM dbo.Pagamentos pg

    JOIN dbo.Contratos c
        ON c.id_contrato = pg.id_contrato

    CROSS JOIN UltimoMes um

    WHERE pg.mes_referencia = um.mes_ref

    GROUP BY c.id_cliente
)

SELECT
    AVG(total_pago) AS ticket_medio_por_cliente

FROM TotalPorCliente;
GO


/* ============================================================================
   04. FATURAMENTO POR PLANO
   ----------------------------------------------------------------------------
   OBJETIVO:
   Comparar a participacao financeira dos planos oferecidos pela empresa.

   LOGICA:
   - Relaciona pagamentos aos contratos correspondentes.
   - Identifica o plano associado a cada contrato.
   - COUNT DISTINCT contabiliza contratos sem duplicidade.
   - SUM consolida os pagamentos registrados por plano.

   INDICADORES:
   - Quantidade de contratos.
   - Faturamento total registrado por plano.

   OBSERVACAO:
   O resultado considera o historico completo de pagamentos.
   ============================================================================ */

SELECT
    pl.nome_plano,
    COUNT(DISTINCT c.id_contrato) AS quantidade_contratos,
    SUM(pg.valor_pago) AS faturamento_total

FROM dbo.Pagamentos pg

JOIN dbo.Contratos c
    ON c.id_contrato = pg.id_contrato

JOIN dbo.Planos pl
    ON pl.id_plano = c.id_plano

GROUP BY pl.nome_plano

ORDER BY faturamento_total DESC;
GO


/* ============================================================================
   05. DESEMPENHO FINANCEIRO POR EQUIPE
   ----------------------------------------------------------------------------
   OBJETIVO:
   Avaliar a contribuicao financeira das equipes e identificar a quantidade
   de contratos atualmente vigentes sob responsabilidade de cada equipe.

   LOGICA:
   - Relaciona equipes aos contratos.
   - Relaciona contratos aos pagamentos.
   - CASE WHEN identifica contratos vigentes na data atual.
   - COUNT DISTINCT contabiliza contratos sem duplicidade.
   - SUM calcula os valores historicamente registrados.

   INDICADORES:
   - Contratos ativos por equipe.
   - Faturamento historico por equipe.

   OBSERVACAO:
   O faturamento considera todos os pagamentos registrados, enquanto
   os contratos ativos sao identificados pela data atual.
   LEFT JOIN permite exibir equipes sem contratos ou pagamentos.
   ============================================================================ */

SELECT
    e.id_equipe,
    e.nome_equipe,

    COUNT(
        DISTINCT CASE
            WHEN c.data_inicio <= CAST(GETDATE() AS DATE)
             AND (
                 c.data_fim IS NULL
                 OR c.data_fim > CAST(GETDATE() AS DATE)
             )
            THEN c.id_contrato
        END
    ) AS contratos_ativos,

    COALESCE(
        SUM(pg.valor_pago),
        0
    ) AS faturamento_total

FROM dbo.Equipes e

LEFT JOIN dbo.Contratos c
    ON c.id_equipe = e.id_equipe

LEFT JOIN dbo.Pagamentos pg
    ON pg.id_contrato = c.id_contrato

GROUP BY
    e.id_equipe,
    e.nome_equipe

ORDER BY faturamento_total DESC;
GO


/* ============================================================================
   06. CLIENTES COM CONTRATOS ENCERRADOS
   ----------------------------------------------------------------------------
   OBJETIVO:
   Identificar contratos encerrados e calcular o tempo de permanencia
   dos clientes na empresa.

   LOGICA:
   - Relaciona contratos aos respectivos clientes.
   - Filtra contratos que possuem data de encerramento.
   - DATEDIFF calcula a diferenca entre inicio e encerramento.

   INDICADOR:
   Tempo de permanencia em dias.

   APLICACAO:
   Permite analisar o historico de relacionamento com clientes e
   identificar oportunidades de melhoria na retencao.
   ============================================================================ */

SELECT
    cl.id_cliente,
    cl.nome_cliente,
    c.data_inicio,
    c.data_fim,

    DATEDIFF(
        DAY,
        c.data_inicio,
        c.data_fim
    ) AS dias_de_permanencia

FROM dbo.Contratos c

JOIN dbo.Clientes cl
    ON cl.id_cliente = c.id_cliente

WHERE c.data_fim IS NOT NULL

ORDER BY c.data_fim;
GO


/* ============================================================================
   07. PROPORCAO HISTORICA DE CONTRATOS ENCERRADOS
   ----------------------------------------------------------------------------
   OBJETIVO:
   Calcular a proporcao de contratos encerrados em relacao ao total
   de contratos registrados no banco de dados.

   LOGICA:
   - CASE WHEN identifica contratos com data_fim preenchida.
   - SUM contabiliza os contratos encerrados.
   - COUNT contabiliza o total de contratos.
   - NULLIF evita divisao por zero.
   - Multiplicacao por 100 converte o resultado em percentual.

   INDICADOR:
   Percentual historico de contratos encerrados.

   OBSERVACAO:
   O resultado representa uma proporcao acumulada, nao uma taxa mensal
   de cancelamento.
   ============================================================================ */

SELECT
    CAST(
        100.0 * SUM(
            CASE
                WHEN data_fim IS NOT NULL THEN 1
                ELSE 0
            END
        ) / NULLIF(COUNT(*), 0)

        AS DECIMAL(10,2)

    ) AS percentual_contratos_encerrados

FROM dbo.Contratos;
GO


/* ============================================================================
   08. RECEITA DE SERVICOS AVULSOS POR TIPO
   ----------------------------------------------------------------------------
   OBJETIVO:
   Analisar o desempenho financeiro dos diferentes tipos de servicos
   avulsos oferecidos pela empresa.

   LOGICA:
   - GROUP BY agrupa os servicos por categoria.
   - COUNT contabiliza a quantidade de servicos registrados.
   - SUM calcula a receita total registrada.
   - AVG calcula o valor medio por servico.

   INDICADORES:
   - Quantidade de servicos.
   - Receita total por categoria.
   - Valor medio por servico.

   APLICACAO:
   Identificar os servicos com maior participacao financeira.
   ============================================================================ */

SELECT
    tipo_servico,
    COUNT(*) AS quantidade_servicos,
    SUM(valor) AS receita_total,
    AVG(valor) AS valor_medio

FROM dbo.ServicosAvulsos

GROUP BY tipo_servico

ORDER BY receita_total DESC;
GO


/* ============================================================================
   09. PAGAMENTOS REALIZADOS COM ATRASO
   ----------------------------------------------------------------------------
   OBJETIVO:
   Identificar pagamentos realizados depois da data de vencimento
   estabelecida pela empresa.

   REGRA DE NEGOCIO:
   Vencimento padrao: dia 10 de cada mes.

   LOGICA:
   - DATEFROMPARTS determina a data de vencimento.
   - DATEDIFF calcula a quantidade de dias de atraso.
   - O filtro seleciona pagamentos realizados apos o vencimento.

   INDICADORES:
   - Cliente.
   - Mes de referencia.
   - Data de vencimento.
   - Data de pagamento.
   - Dias de atraso.

   LIMITACAO:
   A tabela Pagamentos exige data_pagamento NOT NULL.
   Portanto, esta consulta identifica pagamentos atrasados ja realizados,
   mas nao identifica cobrancas ainda pendentes.
   ============================================================================ */

SELECT
    cl.nome_cliente,
    pg.mes_referencia,

    DATEFROMPARTS(
        YEAR(pg.mes_referencia),
        MONTH(pg.mes_referencia),
        10
    ) AS data_vencimento,

    pg.data_pagamento,

    DATEDIFF(
        DAY,
        DATEFROMPARTS(
            YEAR(pg.mes_referencia),
            MONTH(pg.mes_referencia),
            10
        ),
        pg.data_pagamento
    ) AS dias_atraso

FROM dbo.Pagamentos pg

JOIN dbo.Contratos c
    ON c.id_contrato = pg.id_contrato

JOIN dbo.Clientes cl
    ON cl.id_cliente = c.id_cliente

WHERE pg.data_pagamento >
    DATEFROMPARTS(
        YEAR(pg.mes_referencia),
        MONTH(pg.mes_referencia),
        10
    )

ORDER BY dias_atraso DESC;
GO


/* ============================================================================
   10. TOP 5 CLIENTES POR VALOR TOTAL REGISTRADO
   ----------------------------------------------------------------------------
   OBJETIVO:
   Identificar os cinco clientes com maior volume financeiro registrado,
   considerando pagamentos de contratos e valores de servicos avulsos.

   LOGICA:
   - UNION ALL consolida as duas fontes de valores.
   - Relaciona os registros aos respectivos clientes.
   - SUM calcula o valor total por cliente.
   - TOP 5 limita o resultado aos cinco maiores valores.
   - ORDER BY organiza os resultados em ordem decrescente.

   INDICADOR:
   Valor financeiro total registrado por cliente.

   OBSERVACAO:
   Pagamentos representa valores pagos, enquanto ServicosAvulsos.valor
   representa valores registrados para os servicos.
   Portanto, o indicador nao representa necessariamente recebimentos
   efetivos de caixa.
   ============================================================================ */

SELECT TOP 5
    cl.id_cliente,
    cl.nome_cliente,
    SUM(valores.valor) AS valor_total_registrado

FROM dbo.Clientes cl

JOIN (
    -- Valores provenientes de pagamentos de contratos
    SELECT
        c.id_cliente,
        pg.valor_pago AS valor

    FROM dbo.Contratos c

    JOIN dbo.Pagamentos pg
        ON pg.id_contrato = c.id_contrato

    UNION ALL

    -- Valores provenientes de servicos avulsos
    SELECT
        id_cliente,
        valor

    FROM dbo.ServicosAvulsos

) AS valores

    ON valores.id_cliente = cl.id_cliente

GROUP BY
    cl.id_cliente,
    cl.nome_cliente

ORDER BY valor_total_registrado DESC;
GO


/* ============================================================================
   FIM DO MODULO DE CONSULTAS GERENCIAIS
   PROJETO: BRILHO LIMPEZA
============================================================================ */
