-- =============================================================
-- TP1 CBD · 00 — Setup (base comum do grupo)
-- Autor: Henrique
-- Descrição: Remove e cria as tabelas usadas nos exercícios:
--            cópias (CONTRATO, PROCEDIMENTO, CONTRATO_ENTIDADE,
--            CONTRATO_TIPO_CONTRATO), total_contratos e tabelas
--            auxiliares dos Ex. 1b, 2b e 3.
-- Depende de: C##_TP1_2627 (BD do professor, só leitura)
-- =============================================================

-- REMOÇÃO (na 1.ª execução os DROP dão ORA-00942/02289: é normal)
-- Ex. 3
DROP TABLE ALERTA_AJUSTE_DIRETO CASCADE CONSTRAINTS;
DROP TABLE PARAMETRO_LIMITE CASCADE CONSTRAINTS;
DROP TABLE CONTRATO_TIPO_CONTRATO CASCADE CONSTRAINTS;
DROP TABLE CONTRATO_ENTIDADE CASCADE CONSTRAINTS;
DROP SEQUENCE SEQ_ALERTA;

DROP TABLE REGISTA_ALTERACOES_PRECOS CASCADE CONSTRAINTS;
DROP TABLE RESULTADO_LOCALIZACAO CASCADE CONSTRAINTS;
DROP TABLE CONTRATO CASCADE CONSTRAINTS;
DROP TABLE PROCEDIMENTO CASCADE CONSTRAINTS;


-- 1. CÓPIA DE PROCEDIMENTO (+ PK, que o AS SELECT não copia)
CREATE TABLE PROCEDIMENTO AS
    SELECT * FROM C##_TP1_2627.PROCEDIMENTO;

ALTER TABLE PROCEDIMENTO
    ADD CONSTRAINT PK_PROCEDIMENTO PRIMARY KEY (id_procedimento);


-- 2. CÓPIA DE CONTRATO (+ PK e FK para PROCEDIMENTO)
CREATE TABLE CONTRATO AS
    SELECT * FROM C##_TP1_2627.CONTRATO;

ALTER TABLE CONTRATO
    ADD CONSTRAINT PK_CONTRATO PRIMARY KEY (id_contrato);

ALTER TABLE CONTRATO
    ADD CONSTRAINT FK_CONTRATO_PROCEDIMENTO
    FOREIGN KEY (id_procedimento) REFERENCES PROCEDIMENTO (id_procedimento);


-- 3. TOTAL_CONTRATOS (Ex. 2a) — criar e inicializar com a contagem real
ALTER TABLE PROCEDIMENTO
    ADD total_contratos NUMBER DEFAULT 0 NOT NULL;

UPDATE PROCEDIMENTO p
SET total_contratos = (SELECT COUNT(*)
                       FROM CONTRATO c
                       WHERE c.id_procedimento = p.id_procedimento);

COMMIT;

-- 4. RESULTADO_LOCALIZACAO (Ex. 1b) — resultados da Procura_Contratos_Concelho
CREATE TABLE RESULTADO_LOCALIZACAO (
    id_contrato      NUMBER(38),
    objeto           VARCHAR2(2048),
    pais             VARCHAR2(100),
    distrito         VARCHAR2(100),
    concelho         VARCHAR2(100),
    preco_contratual NUMBER(38,2)
);


-- 5. REGISTA_ALTERACOES_PRECOS (Ex. 2b) — auditoria de preços
-- novo_preco aceita NULL: o DELETE regista NULL
CREATE TABLE REGISTA_ALTERACOES_PRECOS (
    id_contrato    NUMBER(38)     NOT NULL,
    objeto         VARCHAR2(2048) NOT NULL,
    preco_antigo   NUMBER(38,2)   NOT NULL,
    novo_preco     NUMBER(38,2),
    data_alteracao DATE           NOT NULL
);


-- 6. EX. 3 — CÓPIA DE CONTRATO_ENTIDADE (+ PK e FK para CONTRATO)
CREATE TABLE CONTRATO_ENTIDADE AS
    SELECT * FROM C##_TP1_2627.CONTRATO_ENTIDADE;

ALTER TABLE CONTRATO_ENTIDADE
    ADD CONSTRAINT PK_CONTRATO_ENTIDADE PRIMARY KEY (id_contrato, id_entidade, papel);

ALTER TABLE CONTRATO_ENTIDADE
    ADD CONSTRAINT FK_CE_CONTRATO
    FOREIGN KEY (id_contrato) REFERENCES CONTRATO (id_contrato) ON DELETE CASCADE;

-- 7. EX. 3 — CÓPIA DE CONTRATO_TIPO_CONTRATO (+ PK e FK para CONTRATO)
CREATE TABLE CONTRATO_TIPO_CONTRATO AS
    SELECT * FROM C##_TP1_2627.CONTRATO_TIPO_CONTRATO;

ALTER TABLE CONTRATO_TIPO_CONTRATO
    ADD CONSTRAINT PK_CONTRATO_TIPO_CONTRATO PRIMARY KEY (id_contrato, id_tipo_contrato);

ALTER TABLE CONTRATO_TIPO_CONTRATO
    ADD CONSTRAINT FK_CTC_CONTRATO
    FOREIGN KEY (id_contrato) REFERENCES CONTRATO (id_contrato) ON DELETE CASCADE;

-- 8. EX. 3 — PARAMETRO_LIMITE
CREATE TABLE PARAMETRO_LIMITE (
    grupo        VARCHAR2(20)  PRIMARY KEY,
    valor_limite NUMBER(38,2)  NOT NULL,
    anos_janela  NUMBER(2)     NOT NULL
);

INSERT INTO PARAMETRO_LIMITE VALUES ('BENS_SERVICOS', 20000, 3);
INSERT INTO PARAMETRO_LIMITE VALUES ('OBRAS', 30000, 3);
COMMIT;

-- 9. EX. 3 — ALERTAS (pares que ultrapassam o limite) + sequência do id
CREATE SEQUENCE SEQ_ALERTA START WITH 1 INCREMENT BY 1;

CREATE TABLE ALERTA_AJUSTE_DIRETO (
    id_alerta        NUMBER         PRIMARY KEY,
    id_adjudicante   NUMBER(38)     NOT NULL,
    id_adjudicatario NUMBER(38)     NOT NULL,
    grupo            VARCHAR2(20)   NOT NULL,
    ano              NUMBER(4)      NOT NULL,
    valor_acumulado  NUMBER(38,2)   NOT NULL,
    valor_limite     NUMBER(38,2)   NOT NULL,
    data_alerta      DATE           NOT NULL,
    CONSTRAINT FK_ALERTA_GRUPO FOREIGN KEY (grupo) REFERENCES PARAMETRO_LIMITE (grupo),
    CONSTRAINT UQ_ALERTA UNIQUE (id_adjudicante, id_adjudicatario, grupo, ano)
);
-- TESTES
-- Cópias com o mesmo nº de linhas que as originais (esperado: iguais)
SELECT (SELECT COUNT(*) FROM CONTRATO)                  AS contrato_copia,
       (SELECT COUNT(*) FROM C##_TP1_2627.CONTRATO)     AS contrato_original,
       (SELECT COUNT(*) FROM PROCEDIMENTO)              AS proc_copia,
       (SELECT COUNT(*) FROM C##_TP1_2627.PROCEDIMENTO) AS proc_original
FROM DUAL;

-- Soma dos totais = nº de contratos (esperado: 4999)
SELECT SUM(total_contratos) AS soma_totais FROM PROCEDIMENTO;

-- Tabelas criadas (esperado: 4)
SELECT table_name FROM USER_TABLES
WHERE table_name IN ('CONTRATO', 'PROCEDIMENTO',
                     'RESULTADO_LOCALIZACAO', 'REGISTA_ALTERACOES_PRECOS');

-- Ex. 3: cópias com o mesmo nº de linhas que as originais (esperado: iguais)
SELECT (SELECT COUNT(*) FROM CONTRATO_ENTIDADE)                    AS ce_copia,
       (SELECT COUNT(*) FROM C##_TP1_2627.CONTRATO_ENTIDADE)       AS ce_original,
       (SELECT COUNT(*) FROM CONTRATO_TIPO_CONTRATO)               AS ctc_copia,
       (SELECT COUNT(*) FROM C##_TP1_2627.CONTRATO_TIPO_CONTRATO)  AS ctc_original
FROM DUAL;

-- Ex. 3: limites (esperado: BENS_SERVICOS 20000 3 e OBRAS 30000 3)
SELECT * FROM PARAMETRO_LIMITE;

-- Ex. 3: tabelas e sequência criadas (esperado: 4 tabelas + SEQ_ALERTA)
SELECT table_name FROM USER_TABLES
WHERE table_name IN ('CONTRATO_ENTIDADE', 'CONTRATO_TIPO_CONTRATO',
                     'PARAMETRO_LIMITE', 'ALERTA_AJUSTE_DIRETO');
SELECT sequence_name FROM USER_SEQUENCES WHERE sequence_name = 'SEQ_ALERTA';

CLEAR SCREEN