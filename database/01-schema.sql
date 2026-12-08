/* ============================================================================
   Projeto: Brilho Limpeza (Negócio Fictício - Gestão & BI)
   Arquivo: schema.sql
   SGBD:    Microsoft SQL Server (T-SQL)
   Objetivo: Criação segura do banco de dados, tabelas, restrições de integridade
             e índices para suporte às consultas gerenciais.
   ============================================================================ */

-- 1. Criação idempotente do banco de dados
-- Evita erro caso o banco já exista e não destrói dados existentes com DROP.
IF DB_ID(N'BrilhoLimpeza') IS NULL
BEGIN
    CREATE DATABASE BrilhoLimpeza;
END
GO

-- Garante que todos os objetos seguintes sejam criados no banco correto (nunca na master)
USE BrilhoLimpeza;
GO

SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

/* ============================================================================
   2. TABELAS DE DOMÍNIO / CADASTRO BASE
   ============================================================================ */

-- Equipes operacionais de limpeza
IF OBJECT_ID(N'dbo.Equipes', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Equipes (
        id_equipe   INT IDENTITY(1,1) NOT NULL,
        nome_equipe NVARCHAR(50)      NOT NULL,

        CONSTRAINT PK_Equipes PRIMARY KEY (id_equipe),
        -- Impede cadastrar duas equipes com exatamente o mesmo nome
        CONSTRAINT UQ_Equipes_Nome UNIQUE (nome_equipe)
    );
END
GO

-- Colaboradores alocados nas equipes
IF OBJECT_ID(N'dbo.Colaboradores', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Colaboradores (
        id_colaborador INT IDENTITY(1,1) NOT NULL,
        nome           NVARCHAR(100)     NOT NULL,
        id_equipe      INT               NOT NULL,
        salario        DECIMAL(10,2)     NOT NULL,
        data_admissao  DATE              NOT NULL,

        CONSTRAINT PK_Colaboradores PRIMARY KEY (id_colaborador),
        CONSTRAINT FK_Colaboradores_Equipes FOREIGN KEY (id_equipe)
            REFERENCES dbo.Equipes(id_equipe),
        -- Regra de negócio: salário deve ser estritamente positivo
        CONSTRAINT CK_Colaboradores_Salario CHECK (salario > 0)
    );
END
GO

-- Carteira de clientes B2B (Escritórios, Consultórios, Lojas)
IF OBJECT_ID(N'dbo.Clientes', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Clientes (
        id_cliente    INT IDENTITY(1,1) NOT NULL,
        nome_cliente  NVARCHAR(100)     NOT NULL,
        tipo_cliente  NVARCHAR(30)      NOT NULL,
        cidade        NVARCHAR(60)      NOT NULL,
        data_cadastro DATE              NOT NULL,

        CONSTRAINT PK_Clientes PRIMARY KEY (id_cliente),
        -- Restringe os segmentos válidos conforme o Business Model da empresa
        CONSTRAINT CK_Clientes_Tipo CHECK (tipo_cliente IN (N'Escritório', N'Consultório', N'Loja'))
    );
END
GO

-- Planos recorrentes comercializados
IF OBJECT_ID(N'dbo.Planos', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Planos (
        id_plano     INT IDENTITY(1,1) NOT NULL,
        nome_plano   NVARCHAR(30)      NOT NULL,
        preco_mensal DECIMAL(10,2)     NOT NULL,

        CONSTRAINT PK_Planos PRIMARY KEY (id_plano),
        CONSTRAINT UQ_Planos_Nome UNIQUE (nome_plano),
        CONSTRAINT CK_Planos_Preco CHECK (preco_mensal > 0),
        CONSTRAINT CK_Planos_Tipo CHECK (nome_plano IN (N'Semanal', N'Quinzenal'))
    );
END
GO

/* ============================================================================
   3. TABELAS OPERACIONAIS E FINANCEIRAS
   ============================================================================ */

-- Contratos recorrentes vinculando cliente, plano e equipe responsável
IF OBJECT_ID(N'dbo.Contratos', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Contratos (
        id_contrato INT IDENTITY(1,1) NOT NULL,
        id_cliente  INT               NOT NULL,
        id_plano    INT               NOT NULL,
        id_equipe   INT               NOT NULL,
        data_inicio DATE              NOT NULL,
        data_fim    DATE              NULL, -- NULL indica contrato vigente/ativo

        CONSTRAINT PK_Contratos PRIMARY KEY (id_contrato),
        CONSTRAINT FK_Contratos_Clientes FOREIGN KEY (id_cliente)
            REFERENCES dbo.Clientes(id_cliente),
        CONSTRAINT FK_Contratos_Planos FOREIGN KEY (id_plano)
            REFERENCES dbo.Planos(id_plano),
        CONSTRAINT FK_Contratos_Equipes FOREIGN KEY (id_equipe)
            REFERENCES dbo.Equipes(id_equipe),
        -- Impede inconsistência temporal (encerramento anterior ao início)
        CONSTRAINT CK_Contratos_Datas CHECK (data_fim IS NULL OR data_fim >= data_inicio)
    );
END
GO

-- Receitas recorrentes mensais vinculadas aos contratos
IF OBJECT_ID(N'dbo.Pagamentos', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Pagamentos (
        id_pagamento   INT IDENTITY(1,1) NOT NULL,
        id_contrato    INT               NOT NULL,
        mes_referencia DATE              NOT NULL, -- Sempre o 1º dia do mês (ex: 2026-01-01)
        valor_pago     DECIMAL(10,2)     NOT NULL,
        data_pagamento DATE              NOT NULL,

        CONSTRAINT PK_Pagamentos PRIMARY KEY (id_pagamento),
        CONSTRAINT FK_Pagamentos_Contratos FOREIGN KEY (id_contrato)
            REFERENCES dbo.Contratos(id_contrato),
        CONSTRAINT CK_Pagamentos_Valor CHECK (valor_pago > 0),
        -- Garante que mes_referencia represente sempre o dia 01 do mês
        CONSTRAINT CK_Pagamentos_DiaReferencia CHECK (DAY(mes_referencia) = 1),
        -- Evita cobrança/baixa duplicada para o mesmo contrato na mesma competência
        CONSTRAINT UQ_Pagamentos_Contrato_Mes UNIQUE (id_contrato, mes_referencia)
    );
END
GO

-- Receitas pontuais (não recorrentes) por cliente
IF OBJECT_ID(N'dbo.ServicosAvulsos', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.ServicosAvulsos (
        id_servico   INT IDENTITY(1,1) NOT NULL,
        id_cliente   INT               NOT NULL,
        tipo_servico NVARCHAR(50)      NOT NULL, -- Ex: Limpeza pós-obra, Vidros
        valor        DECIMAL(10,2)     NOT NULL,
        data_servico DATE              NOT NULL,

        CONSTRAINT PK_ServicosAvulsos PRIMARY KEY (id_servico),
        CONSTRAINT FK_ServicosAvulsos_Clientes FOREIGN KEY (id_cliente)
            REFERENCES dbo.Clientes(id_cliente),
        CONSTRAINT CK_ServicosAvulsos_Valor CHECK (valor > 0)
    );
END
GO

/* ============================================================================
   4. ÍNDICES PARA PERFORMANCE EM CONSULTAS ANALÍTICAS (JOINs e Filtros)
   O SQL Server não cria índices automaticamente em colunas de FOREIGN KEY.
   ============================================================================ */

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_Colaboradores_IdEquipe' AND object_id = OBJECT_ID(N'dbo.Colaboradores'))
    CREATE INDEX IX_Colaboradores_IdEquipe ON dbo.Colaboradores(id_equipe);

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_Contratos_IdCliente' AND object_id = OBJECT_ID(N'dbo.Contratos'))
    CREATE INDEX IX_Contratos_IdCliente ON dbo.Contratos(id_cliente);

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_Contratos_IdEquipe' AND object_id = OBJECT_ID(N'dbo.Contratos'))
    CREATE INDEX IX_Contratos_IdEquipe ON dbo.Contratos(id_equipe);

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_Pagamentos_MesReferencia' AND object_id = OBJECT_ID(N'dbo.Pagamentos'))
    CREATE INDEX IX_Pagamentos_MesReferencia ON dbo.Pagamentos(mes_referencia) INCLUDE (id_contrato, valor_pago, data_pagamento);

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_ServicosAvulsos_DataServico' AND object_id = OBJECT_ID(N'dbo.ServicosAvulsos'))
    CREATE INDEX IX_ServicosAvulsos_DataServico ON dbo.ServicosAvulsos(data_servico) INCLUDE (id_cliente, tipo_servico, valor);
GO
