/* ============================================================================
   Projeto: Brilho Limpeza (Negócio Fictício - Gestão & BI)
   Arquivo: dados.sql
   SGBD:    Microsoft SQL Server (T-SQL)
   Objetivo: Carga inicial de dados fictícios coerentes com o modelo de negócio
             (equipes, colaboradores, planos, clientes, contratos, pagamentos e
             serviços avulsos), executada de forma atômica e segura.

   Nota sobre IDs e reexecução:
   - As tabelas usam IDENTITY(1,1), portanto os IDs referenciados em Contratos,
     Pagamentos e ServicosAvulsos assumem uma base recém-criada a partir do 1.
   - Se já existirem dados nas tabelas, executar novamente sem limpar gerará
     duplicidades ou violação de UNIQUE (ex.: UQ_Pagamentos_Contrato_Mes).
   ============================================================================ */

USE BrilhoLimpeza;
GO

SET NOCOUNT ON;
SET XACT_ABORT ON; -- Garante aborto imediato em erros críticos de execução/transação
GO

BEGIN TRY
    BEGIN TRANSACTION;

    /* ------------------------------------------------------------------------
       1. Equipes operacionais e colaboradores (custos de mão de obra)
       ------------------------------------------------------------------------ */
    INSERT INTO dbo.Equipes (nome_equipe) VALUES
        (N'Equipe 1'),
        (N'Equipe 2');

    INSERT INTO dbo.Colaboradores (nome, id_equipe, salario, data_admissao) VALUES
        (N'Marcos Vinícius', 1, 1700.00, '2026-01-01'),
        (N'Juliana Reis',    1, 1700.00, '2026-01-01'),
        (N'Patrícia Alves',  2, 1700.00, '2026-01-08'),
        (N'Rodrigo Sanches', 2, 1700.00, '2026-01-08');

    /* ------------------------------------------------------------------------
       2. Planos recorrentes e carteira de clientes
       ------------------------------------------------------------------------ */
    INSERT INTO dbo.Planos (nome_plano, preco_mensal) VALUES
        (N'Semanal',   750.00),
        (N'Quinzenal', 480.00);

    INSERT INTO dbo.Clientes (nome_cliente, tipo_cliente, cidade, data_cadastro) VALUES
        (N'Contabilidade Rio Branco',         N'Escritório',  N'Canoas',        '2026-01-01'),
        (N'Clínica Vitalis',                  N'Consultório', N'Novo Hamburgo', '2026-01-08'),
        (N'Loja Veste Bem',                   N'Loja',        N'Porto Alegre',  '2026-02-05'),
        (N'Escritório Lemos & Assoc.',        N'Escritório',  N'Canoas',        '2026-02-18'),
        (N'Consultório Dr. Aguiar',           N'Consultório', N'Canoas',        '2026-03-19'),
        (N'Studio Criativo MR',               N'Escritório',  N'Gravataí',      '2026-03-02'),
        (N'Loja Ponto Certo',                 N'Loja',        N'Canoas',        '2026-04-03'),
        (N'Clínica OdontoVida',               N'Consultório', N'Porto Alegre',  '2026-04-08'),
        (N'Escritório Fatore Advocacia',      N'Escritório',  N'São Leopoldo',  '2026-05-20'),
        (N'Consultório Psico Bem-Estar',      N'Consultório', N'Canoas',        '2026-05-18'),
        (N'Loja Casa & Cia',                  N'Loja',        N'Porto Alegre',  '2026-06-18'),
        (N'Contabilidade Zanin',              N'Escritório',  N'Gravataí',      '2026-06-08'),
        (N'Clínica DermaPlus',                N'Consultório', N'Gravataí',      '2026-07-19'),
        (N'Escritório Imobiliária Horizonte', N'Escritório',  N'Novo Hamburgo', '2026-07-01'),
        (N'Loja TechStore',                   N'Loja',        N'Porto Alegre',  '2026-08-14'),
        (N'Consultório Fisio Ativa',          N'Consultório', N'Novo Hamburgo', '2026-08-09'),
        (N'Escritório Despachante Sul',       N'Escritório',  N'Porto Alegre',  '2026-09-07'),
        (N'Clínica Visão Clara',              N'Consultório', N'Novo Hamburgo', '2026-09-04'),
        (N'Loja Mundo Pet',                   N'Loja',        N'Canoas',        '2026-10-13'),
        (N'Escritório Contábil Nova Era',     N'Escritório',  N'Canoas',        '2026-10-12');

    /* ------------------------------------------------------------------------
       3. Contratos recorrentes (inclui contratos encerrados para análise de churn)
       - Contrato 6: encerrado em 2026-06-02
       - Contrato 15: encerrado em 2026-11-14
       - Demais: data_fim = NULL (vigentes na base simulada)
       ------------------------------------------------------------------------ */
    INSERT INTO dbo.Contratos (id_cliente, id_plano, id_equipe, data_inicio, data_fim) VALUES
        (1,  2, 1, '2026-01-01', NULL),
        (2,  2, 2, '2026-01-08', NULL),
        (3,  1, 1, '2026-02-05', NULL),
        (4,  2, 2, '2026-02-18', NULL),
        (5,  1, 1, '2026-03-19', NULL),
        (6,  1, 2, '2026-03-02', '2026-06-02'),
        (7,  2, 1, '2026-04-03', NULL),
        (8,  1, 2, '2026-04-08', NULL),
        (9,  2, 1, '2026-05-20', NULL),
        (10, 1, 2, '2026-05-18', NULL),
        (11, 1, 1, '2026-06-18', NULL),
        (12, 1, 2, '2026-06-08', NULL),
        (13, 2, 1, '2026-07-19', NULL),
        (14, 1, 2, '2026-07-01', NULL),
        (15, 2, 1, '2026-08-14', '2026-11-14'),
        (16, 1, 2, '2026-08-09', NULL),
        (17, 1, 1, '2026-09-07', NULL),
        (18, 2, 2, '2026-09-04', NULL),
        (19, 1, 1, '2026-10-13', NULL),
        (20, 1, 2, '2026-10-12', NULL);

    /* ------------------------------------------------------------------------
       4. Histórico de pagamentos mensais
       - mes_referencia padronizado no 1º dia de cada mês
       - Alguns registros têm data_pagamento no dia 12 para testar análises de atraso
       ------------------------------------------------------------------------ */
    INSERT INTO dbo.Pagamentos (id_contrato, mes_referencia, valor_pago, data_pagamento) VALUES
        (1,  '2026-01-01', 480.00, '2026-01-05'),
        (1,  '2026-02-01', 480.00, '2026-02-05'),
        (1,  '2026-03-01', 480.00, '2026-03-05'),
        (1,  '2026-04-01', 480.00, '2026-04-05'),
        (1,  '2026-05-01', 480.00, '2026-05-05'),
        (1,  '2026-06-01', 480.00, '2026-06-05'),
        (1,  '2026-07-01', 480.00, '2026-07-05'),
        (1,  '2026-08-01', 480.00, '2026-08-05'),
        (1,  '2026-09-01', 480.00, '2026-09-12'),
        (1,  '2026-10-01', 480.00, '2026-10-05'),
        (2,  '2026-01-01', 480.00, '2026-01-05'),
        (2,  '2026-02-01', 480.00, '2026-02-05'),
        (2,  '2026-03-01', 480.00, '2026-03-05'),
        (2,  '2026-04-01', 480.00, '2026-04-05'),
        (2,  '2026-05-01', 480.00, '2026-05-05'),
        (2,  '2026-06-01', 480.00, '2026-06-05'),
        (2,  '2026-07-01', 480.00, '2026-07-05'),
        (2,  '2026-08-01', 480.00, '2026-08-12'),
        (2,  '2026-09-01', 480.00, '2026-09-05'),
        (2,  '2026-10-01', 480.00, '2026-10-05'),
        (3,  '2026-02-01', 750.00, '2026-02-05'),
        (3,  '2026-03-01', 750.00, '2026-03-05'),
        (3,  '2026-04-01', 750.00, '2026-04-05'),
        (3,  '2026-05-01', 750.00, '2026-05-05'),
        (3,  '2026-06-01', 750.00, '2026-06-05'),
        (3,  '2026-07-01', 750.00, '2026-07-05'),
        (3,  '2026-08-01', 750.00, '2026-08-12'),
        (3,  '2026-09-01', 750.00, '2026-09-05'),
        (3,  '2026-10-01', 750.00, '2026-10-05'),
        (4,  '2026-02-01', 480.00, '2026-02-05'),
        (4,  '2026-03-01', 480.00, '2026-03-05'),
        (4,  '2026-04-01', 480.00, '2026-04-05'),
        (4,  '2026-05-01', 480.00, '2026-05-05'),
        (4,  '2026-06-01', 480.00, '2026-06-05'),
        (4,  '2026-07-01', 480.00, '2026-07-05'),
        (4,  '2026-08-01', 480.00, '2026-08-12'),
        (4,  '2026-09-01', 480.00, '2026-09-05'),
        (4,  '2026-10-01', 480.00, '2026-10-05'),
        (5,  '2026-03-01', 750.00, '2026-03-05'),
        (5,  '2026-04-01', 750.00, '2026-04-05'),
        (5,  '2026-05-01', 750.00, '2026-05-05'),
        (5,  '2026-06-01', 750.00, '2026-06-05'),
        (5,  '2026-07-01', 750.00, '2026-07-05'),
        (5,  '2026-08-01', 750.00, '2026-08-05'),
        (5,  '2026-09-01', 750.00, '2026-09-12'),
        (5,  '2026-10-01', 750.00, '2026-10-05'),
        (6,  '2026-03-01', 750.00, '2026-03-05'),
        (6,  '2026-04-01', 750.00, '2026-04-05'),
        (6,  '2026-05-01', 750.00, '2026-05-05'),
        (6,  '2026-06-01', 750.00, '2026-06-05'),
        (7,  '2026-04-01', 480.00, '2026-04-05'),
        (7,  '2026-05-01', 480.00, '2026-05-05'),
        (7,  '2026-06-01', 480.00, '2026-06-05'),
        (7,  '2026-07-01', 480.00, '2026-07-12'),
        (7,  '2026-08-01', 480.00, '2026-08-05'),
        (7,  '2026-09-01', 480.00, '2026-09-05'),
        (7,  '2026-10-01', 480.00, '2026-10-05'),
        (8,  '2026-04-01', 750.00, '2026-04-05'),
        (8,  '2026-05-01', 750.00, '2026-05-05'),
        (8,  '2026-06-01', 750.00, '2026-06-05'),
        (8,  '2026-07-01', 750.00, '2026-07-05'),
        (8,  '2026-08-01', 750.00, '2026-08-05'),
        (8,  '2026-09-01', 750.00, '2026-09-12'),
        (8,  '2026-10-01', 750.00, '2026-10-05'),
        (9,  '2026-05-01', 480.00, '2026-05-05'),
        (9,  '2026-06-01', 480.00, '2026-06-05'),
        (9,  '2026-07-01', 480.00, '2026-07-05'),
        (9,  '2026-08-01', 480.00, '2026-08-05'),
        (9,  '2026-09-01', 480.00, '2026-09-05'),
        (9,  '2026-10-01', 480.00, '2026-10-05'),
        (10, '2026-05-01', 750.00, '2026-05-05'),
        (10, '2026-06-01', 750.00, '2026-06-12'),
        (10, '2026-07-01', 750.00, '2026-07-05'),
        (10, '2026-08-01', 750.00, '2026-08-05'),
        (10, '2026-09-01', 750.00, '2026-09-05'),
        (10, '2026-10-01', 750.00, '2026-10-05'),
        (11, '2026-06-01', 750.00, '2026-06-05'),
        (11, '2026-07-01', 750.00, '2026-07-05'),
        (11, '2026-08-01', 750.00, '2026-08-05'),
        (11, '2026-09-01', 750.00, '2026-09-05'),
        (11, '2026-10-01', 750.00, '2026-10-12'),
        (12, '2026-06-01', 750.00, '2026-06-05'),
        (12, '2026-07-01', 750.00, '2026-07-05'),
        (12, '2026-08-01', 750.00, '2026-08-05'),
        (12, '2026-09-01', 750.00, '2026-09-05'),
        (12, '2026-10-01', 750.00, '2026-10-05'),
        (13, '2026-07-01', 480.00, '2026-07-05'),
        (13, '2026-08-01', 480.00, '2026-08-05'),
        (13, '2026-09-01', 480.00, '2026-09-05'),
        (13, '2026-10-01', 480.00, '2026-10-12'),
        (14, '2026-07-01', 750.00, '2026-07-05'),
        (14, '2026-08-01', 750.00, '2026-08-05'),
        (14, '2026-09-01', 750.00, '2026-09-05'),
        (14, '2026-10-01', 750.00, '2026-10-05'),
        (15, '2026-08-01', 480.00, '2026-08-05'),
        (15, '2026-09-01', 480.00, '2026-09-05'),
        (15, '2026-10-01', 480.00, '2026-10-05'),
        (15, '2026-11-01', 480.00, '2026-11-05'),
        (16, '2026-08-01', 750.00, '2026-08-12'),
        (16, '2026-09-01', 750.00, '2026-09-05'),
        (16, '2026-10-01', 750.00, '2026-10-05'),
        (17, '2026-09-01', 750.00, '2026-09-05'),
        (17, '2026-10-01', 750.00, '2026-10-05'),
        (18, '2026-09-01', 480.00, '2026-09-05'),
        (18, '2026-10-01', 480.00, '2026-10-05'),
        (19, '2026-10-01', 750.00, '2026-10-05'),
        (20, '2026-10-01', 750.00, '2026-10-05');

    /* ------------------------------------------------------------------------
       5. Serviços pontuais / avulsos (receita complementar)
       ------------------------------------------------------------------------ */
    INSERT INTO dbo.ServicosAvulsos (id_cliente, tipo_servico, valor, data_servico) VALUES
        (3,  N'Limpeza pós-obra', 850.00, '2026-03-10'),
        (7,  N'Vidros',           350.00, '2026-05-22'),
        (11, N'Limpeza pós-obra', 920.00, '2026-07-14'),
        (14, N'Vidros',           300.00, '2026-09-02'),
        (19, N'Limpeza pós-obra', 780.00, '2026-10-25');

    COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0
        ROLLBACK TRANSACTION;
    THROW;
END CATCH;
GO

SET NOCOUNT OFF;
GO

-- Conferência de volumetria após a carga
SELECT N'Equipes'         AS tabela, COUNT(*) AS total_registros FROM dbo.Equipes
UNION ALL
SELECT N'Colaboradores'   AS tabela, COUNT(*) AS total_registros FROM dbo.Colaboradores
UNION ALL
SELECT N'Planos'          AS tabela, COUNT(*) AS total_registros FROM dbo.Planos
UNION ALL
SELECT N'Clientes'        AS tabela, COUNT(*) AS total_registros FROM dbo.Clientes
UNION ALL
SELECT N'Contratos'       AS tabela, COUNT(*) AS total_registros FROM dbo.Contratos
UNION ALL
SELECT N'Pagamentos'      AS tabela, COUNT(*) AS total_registros FROM dbo.Pagamentos
UNION ALL
SELECT N'ServicosAvulsos' AS tabela, COUNT(*) AS total_registros FROM dbo.ServicosAvulsos;
```[cite: 8]

### O que mudou na prática
* **Separação de responsabilidades no repositório:** Este ficheiro agora tem identidade própria (`dados.sql`), distinto do `schema.sql`, para não haver confusão entre estrutura e carga de dados[cite: 8].
* **`SET XACT_ABORT ON`:** Em T-SQL, faz com que qualquer erro de execução aborte a transação de forma consistente dentro do `BEGIN TRY ... BEGIN CATCH`, evitando estados intermédios.
* **Prefixo `N'...'` e `dbo.`:** Alinha com os tipos `NVARCHAR` e o esquema padrão `dbo` do `schema.sql` revisado.

Queres que façamos agora a mesma revisão crítica e comentada nas **10 consultas de gestão** para que fiquem no mesmo nível para o teu GitHub?
