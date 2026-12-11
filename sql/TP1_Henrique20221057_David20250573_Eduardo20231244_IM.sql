-- ===========================================================================================
-- TP1 
-- Grupo: Henrique Matos 20221057 · David Geraldes 20250573 · Eduardo Paulino 20231244
-- ===========================================================================================

SET SERVEROUTPUT ON;

-- #############################################################
-- SETUP 
-- #############################################################

-- DROPS 
DROP TABLE REGISTA_ALTERACOES_PRECOS CASCADE CONSTRAINTS;
DROP TABLE RESULTADO_LOCALIZACAO CASCADE CONSTRAINTS;
DROP TABLE CONTRATO CASCADE CONSTRAINTS;
DROP TABLE PROCEDIMENTO CASCADE CONSTRAINTS;


-- CÓPIA DO PROCEDIMENTO 
CREATE TABLE PROCEDIMENTO AS
    SELECT * FROM C##_TP1_2627.PROCEDIMENTO;

ALTER TABLE PROCEDIMENTO
    ADD CONSTRAINT PK_PROCEDIMENTO PRIMARY KEY (id_procedimento);


-- CÓPIA DO CONTRATO 
CREATE TABLE CONTRATO AS
    SELECT * FROM C##_TP1_2627.CONTRATO;

ALTER TABLE CONTRATO
    ADD CONSTRAINT PK_CONTRATO PRIMARY KEY (id_contrato);

ALTER TABLE CONTRATO
    ADD CONSTRAINT FK_CONTRATO_PROCEDIMENTO
    FOREIGN KEY (id_procedimento) REFERENCES PROCEDIMENTO (id_procedimento);


-- TOTAL_CONTRATOS (2a) 
ALTER TABLE PROCEDIMENTO
    ADD total_contratos NUMBER DEFAULT 0 NOT NULL;

UPDATE PROCEDIMENTO p
SET total_contratos = (SELECT COUNT(*)
                       FROM CONTRATO c
                       WHERE c.id_procedimento = p.id_procedimento);

COMMIT;

-- RESULTADO_LOCALIZACAO (1b)
CREATE TABLE RESULTADO_LOCALIZACAO (
    id_contrato      NUMBER(38),
    objeto           VARCHAR2(2048),
    pais             VARCHAR2(100),
    distrito         VARCHAR2(100),
    concelho         VARCHAR2(100),
    preco_contratual NUMBER(38,2)
);


-- REGISTA_ALTERACOES_PRECOS (2b) 
CREATE TABLE REGISTA_ALTERACOES_PRECOS (
    id_contrato    NUMBER(38)     NOT NULL,
    objeto         VARCHAR2(2048) NOT NULL,
    preco_antigo   NUMBER(38,2)   NOT NULL,
    novo_preco     NUMBER(38,2),
    data_alteracao DATE           NOT NULL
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
                     
                     
                     

-- #############################################################
-- EXERCÍCIO 1a
-- #############################################################

CREATE OR REPLACE PROCEDURE Resumo_Entidade (p_nome IN VARCHAR2) IS
    CURSOR c_entidades IS
        SELECT id_entidade, designacao, identificador_fiscal
        FROM C##_TP1_2627.ENTIDADE
        WHERE INSTR(UPPER(designacao), UPPER(p_nome)) > 0
        ORDER BY designacao;

    v_total       NUMBER;   
    v_n_adj       NUMBER;   
    v_valor_adj   NUMBER;   
    v_n_atario    NUMBER;   
    v_valor_atario NUMBER; 
    v_encontradas NUMBER := 0;  
BEGIN
    FOR r_entidade IN c_entidades LOOP
        v_encontradas := v_encontradas + 1;

        SELECT COUNT(DISTINCT id_contrato)
        INTO v_total
        FROM C##_TP1_2627.CONTRATO_ENTIDADE
        WHERE id_entidade = r_entidade.id_entidade;

        SELECT COUNT(*), NVL(SUM(preco_contratual), 0)
        INTO v_n_adj, v_valor_adj
        FROM C##_TP1_2627.CONTRATO
        WHERE id_contrato IN (SELECT id_contrato
                              FROM C##_TP1_2627.CONTRATO_ENTIDADE
                              WHERE id_entidade = r_entidade.id_entidade
                              AND papel = 'ADJUDICANTE');

        SELECT COUNT(*), NVL(SUM(preco_contratual), 0)
        INTO v_n_atario, v_valor_atario
        FROM C##_TP1_2627.CONTRATO
        WHERE id_contrato IN (SELECT id_contrato
                              FROM C##_TP1_2627.CONTRATO_ENTIDADE
                              WHERE id_entidade = r_entidade.id_entidade
                              AND papel = 'ADJUDICATARIO');

        DBMS_OUTPUT.PUT_LINE('Entidade: ' || r_entidade.designacao);
        DBMS_OUTPUT.PUT_LINE('ID: ' || r_entidade.id_entidade ||
                             ' | Identificador fiscal: ' ||
                             NVL(r_entidade.identificador_fiscal, '-'));
        DBMS_OUTPUT.PUT_LINE('Total de contratos distintos: ' || v_total);
        DBMS_OUTPUT.PUT_LINE('Como adjudicante: ' || v_n_adj || ' contratos');
        DBMS_OUTPUT.PUT_LINE('Valor dos contratos como adjudicante: ' ||
            TO_CHAR(v_valor_adj, 'FM999G999G999G990D00', 'NLS_NUMERIC_CHARACTERS='',.'''));
        DBMS_OUTPUT.PUT_LINE('Como adjudicatário: ' || v_n_atario || ' contratos');
        DBMS_OUTPUT.PUT_LINE('Valor dos contratos como adjudicatário: ' ||
            TO_CHAR(v_valor_atario, 'FM999G999G999G990D00', 'NLS_NUMERIC_CHARACTERS='',.'''));
        DBMS_OUTPUT.PUT_LINE('----------------------------------------');
    END LOOP;
    IF v_encontradas = 0 THEN
        DBMS_OUTPUT.PUT_LINE('Não foram encontradas entidades com "' || p_nome || '".');
    END IF;
END;
/

-- =============================================================
-- TESTES
-- =============================================================

-- Teste 1: entidade do enunciado
-- Esperado: Município de Castelo Branco em 1.º, ID 2007, NIF 501143530,
--           7 contratos, 637.252,34 como adjudicante, 0 / 0,00 como adjudicatário
BEGIN
    Resumo_Entidade('Castelo Branco');
END;
/

-- Teste 2: minúsculas 
-- Esperado: o mesmo resultado do teste 1
BEGIN
    Resumo_Entidade('castelo branco');
END;
/

-- Teste 3: nome inexistente
-- Esperado: mensagem "Não foram encontradas entidades com ..."
BEGIN
    Resumo_Entidade('XYZ inexistente');
END;
/

-- Teste 4: empresa adjudicatária (testa o outro papel e o NIF a NULL)
-- Esperado: 2 entidades
--   PETROGAL, S.A. (ID 263, NIF "-"): 2 contratos como adjudicatário, 54.598,75
--   Petrogal, S.A. (ID 123): 59 contratos como adjudicatário, 13.413.578,76
--   ambas com 0 / 0,00 como adjudicante
BEGIN
    Resumo_Entidade('petrogal');
END;
/

-- #############################################################
-- EXERCÍCIO 1b
-- #############################################################

-- Retorna 0 se encontrou contratos, 1 se não encontrou ou deu erro
-- Formato assumido: "Pais, Distrito, Concelho"
-- Ignora maiúsculas, mas não acentos

CREATE OR REPLACE FUNCTION Procura_Contratos_Concelho (p_distrito IN VARCHAR2,
                                                       p_concelho IN VARCHAR2)
RETURN NUMBER IS
    CURSOR c_locais IS
        SELECT c.id_contrato, c.objeto, c.preco_contratual, l.descricao
        FROM C##_TP1_2627.CONTRATO c,
             C##_TP1_2627.CONTRATO_LOCAL_EXECUCAO cl,
             C##_TP1_2627.LOCAL_EXECUCAO l
        WHERE c.id_contrato = cl.id_contrato
        AND cl.id_local_execucao = l.id_local_execucao
        AND INSTR(l.descricao, ',', 1, 2) > 0;

    v_virg1     NUMBER;          
    v_virg2     NUMBER;         
    v_pais      VARCHAR2(4000);
    v_distrito  VARCHAR2(4000);
    v_concelho  VARCHAR2(4000);
    v_existe    NUMBER;          
    v_inseridos NUMBER := 0;
BEGIN
    DELETE FROM RESULTADO_LOCALIZACAO;

    FOR r_local IN c_locais LOOP
        v_virg1    := INSTR(r_local.descricao, ',', 1, 1);
        v_virg2    := INSTR(r_local.descricao, ',', 1, 2);
        v_pais     := SUBSTR(r_local.descricao, 1, v_virg1 - 1);
        v_distrito := SUBSTR(r_local.descricao, v_virg1 + 2, v_virg2 - v_virg1 - 2);
        v_concelho := SUBSTR(r_local.descricao, v_virg2 + 2);

        IF UPPER(v_distrito) = UPPER(p_distrito)
           AND UPPER(v_concelho) = UPPER(p_concelho) THEN
            SELECT COUNT(*) INTO v_existe
            FROM RESULTADO_LOCALIZACAO
            WHERE id_contrato = r_local.id_contrato;

            IF v_existe = 0 THEN
                INSERT INTO RESULTADO_LOCALIZACAO
                    (id_contrato, objeto, pais, distrito, concelho, preco_contratual)
                VALUES (r_local.id_contrato, r_local.objeto, v_pais,
                        v_distrito, v_concelho, r_local.preco_contratual);
                v_inseridos := v_inseridos + 1;
            END IF;
        END IF;
    END LOOP;

    COMMIT;

    IF v_inseridos > 0 THEN
        RETURN 0;
    ELSE
        RETURN 1;
    END IF;
EXCEPTION
    WHEN OTHERS THEN
        ROLLBACK;  
        RETURN 1;
END;
/

-- =============================================================
-- TESTES
-- =============================================================

-- Teste 0: confirma o formato assumido (nenhuma descrição com 3.ª vírgula)
-- Esperado: 0 linhas
SELECT descricao FROM C##_TP1_2627.LOCAL_EXECUCAO
WHERE INSTR(descricao, ',', 1, 3) > 0;

-- Teste 1
-- Esperado: Retorno: 0 e 11 contratos (Portugal, Castelo Branco, Covilhã)
DECLARE
    v_ret NUMBER;
BEGIN
    v_ret := Procura_Contratos_Concelho('Castelo Branco', 'Covilhã');
    DBMS_OUTPUT.PUT_LINE('Teste 1 - Retorno: ' || v_ret);
END;
/
SELECT COUNT(*) AS n_contratos FROM RESULTADO_LOCALIZACAO;

-- Teste 2: minúsculas
-- Esperado: Retorno: 0 e os mesmos 11 contratos
DECLARE
    v_ret NUMBER;
BEGIN
    v_ret := Procura_Contratos_Concelho('castelo branco', 'covilhã');
    DBMS_OUTPUT.PUT_LINE('Teste 2 - Retorno: ' || v_ret);
END;
/
SELECT COUNT(*) AS n_contratos FROM RESULTADO_LOCALIZACAO;

-- Teste 3: chamar duas vezes seguidas (o DELETE limpa antes)
-- Esperado: 11 contratos e não 22 (a tabela não acumula)
DECLARE
    v_ret NUMBER;
BEGIN
    v_ret := Procura_Contratos_Concelho('Castelo Branco', 'Covilhã');
    v_ret := Procura_Contratos_Concelho('Castelo Branco', 'Covilhã');
    DBMS_OUTPUT.PUT_LINE('Teste 3 - Retorno: ' || v_ret);
END;
/
SELECT COUNT(*) AS n_contratos FROM RESULTADO_LOCALIZACAO;

-- Teste 4: concelho inexistente
-- Esperado: Retorno: 1 e tabela vazia (0 contratos)
DECLARE
    v_ret NUMBER;
BEGIN
    v_ret := Procura_Contratos_Concelho('Castelo Branco', 'Concelho Inexistente');
    DBMS_OUTPUT.PUT_LINE('Teste 4 - Retorno: ' || v_ret);
END;
/
SELECT COUNT(*) AS n_contratos FROM RESULTADO_LOCALIZACAO;

-- #############################################################
-- EXERCÍCIO 2a
-- #############################################################

-- INSERT
CREATE OR REPLACE TRIGGER ActualizaTotalContratos
AFTER INSERT ON CONTRATO
FOR EACH ROW
BEGIN 
    UPDATE PROCEDIMENTO
    SET total_contratos = total_contratos + 1
    WHERE id_procedimento = :NEW.id_procedimento;
END;
/

-- DELETE
CREATE OR REPLACE TRIGGER ActualizaTotalContratos_DEL
AFTER DELETE ON CONTRATO
FOR EACH ROW
BEGIN
    UPDATE PROCEDIMENTO
    SET total_contratos = total_contratos - 1
    WHERE id_procedimento = :OLD.id_procedimento;
END;
/

-- UPDATE
CREATE OR REPLACE TRIGGER ActualizaTotalContratos_UPD
AFTER UPDATE OF id_procedimento ON CONTRATO
FOR EACH ROW
WHEN (OLD.id_procedimento <> NEW.id_procedimento)
BEGIN
    UPDATE PROCEDIMENTO
    SET total_contratos = total_contratos - 1
    WHERE id_procedimento = :OLD.id_procedimento;
    
    UPDATE PROCEDIMENTO
    SET total_contratos = total_contratos + 1
    WHERE id_procedimento = :NEW.id_procedimento;
END;
/

-- =============================================================
-- TESTES
-- =============================================================

-- Procedimentos 6716930 e 7074903 (Ambos com 1)
SELECT id_procedimento, total_contratos FROM PROCEDIMENTO
WHERE id_procedimento IN (6716930, 7074903);

-- INSERT no 6716930 (esperado: 2 e 1)
INSERT INTO CONTRATO (id_contrato, id_procedimento, objeto,
                      data_publicacao, preco_contratual, prazo_execucao)
VALUES (99999999, 6716930, 'Contrato de teste 2a', SYSDATE, 1000, 30);

SELECT id_procedimento, total_contratos FROM PROCEDIMENTO
WHERE id_procedimento IN (6716930, 7074903);

-- UPDATE para 7074903 (esperado: 1 e 2)
UPDATE CONTRATO SET id_procedimento = 7074903 WHERE id_contrato = 99999999;

SELECT id_procedimento, total_contratos FROM PROCEDIMENTO
WHERE id_procedimento IN (6716930, 7074903);

-- UPDATE para o mesmo procedimento (esperado: sem alteração, 1 e 2)
UPDATE CONTRATO SET id_procedimento = 7074903 WHERE id_contrato = 99999999;

SELECT id_procedimento, total_contratos FROM PROCEDIMENTO
WHERE id_procedimento IN (6716930, 7074903);

-- UPDATE de outra coluna (esperado: sem alteração, 1 e 2)
UPDATE CONTRATO SET objeto = 'Teste alterado' WHERE id_contrato = 99999999;

SELECT id_procedimento, total_contratos FROM PROCEDIMENTO
WHERE id_procedimento IN (6716930, 7074903);

-- DELETE (esperado: 1 e 1)
DELETE FROM CONTRATO WHERE id_contrato = 99999999;

SELECT id_procedimento, total_contratos FROM PROCEDIMENTO
WHERE id_procedimento IN (6716930, 7074903);

ROLLBACK;

-- #############################################################
-- EXERCÍCIO 2b
-- #############################################################

CREATE OR REPLACE TRIGGER AuditaPrecosContratos
AFTER UPDATE OF preco_contratual OR DELETE ON CONTRATO
FOR EACH ROW
WHEN (NEW.id_contrato IS NULL OR OLD.preco_contratual <> NEW.preco_contratual)
BEGIN
    INSERT INTO REGISTA_ALTERACOES_PRECOS
        (id_contrato, objeto, preco_antigo, novo_preco, data_alteracao)
    VALUES
        (:OLD.id_contrato, :OLD.objeto, :OLD.preco_contratual,
         :NEW.preco_contratual, SYSDATE);
END;
/

-- =============================================================
-- TESTES
-- =============================================================

-- Teste 1: preço diferente
-- Esperado: 1 registo (120310 -> 120410) com data e hora
UPDATE CONTRATO SET preco_contratual = preco_contratual + 100
WHERE id_contrato = 12026866;

SELECT id_contrato, preco_antigo, novo_preco,
       TO_CHAR(data_alteracao, 'DD-MM-YYYY HH24:MI:SS') AS data_alteracao
FROM REGISTA_ALTERACOES_PRECOS;
ROLLBACK;

-- Teste 2: mesmo preço
-- Esperado: no rows selected
UPDATE CONTRATO SET preco_contratual = preco_contratual
WHERE id_contrato = 12026866;

SELECT * FROM REGISTA_ALTERACOES_PRECOS;
ROLLBACK;

-- Teste 3: altera outra coluna
-- Esperado: no rows selected
UPDATE CONTRATO SET objeto = objeto || ' (teste)'
WHERE id_contrato = 12026866;

SELECT * FROM REGISTA_ALTERACOES_PRECOS;
ROLLBACK;

-- Teste 4: remoção (também dispara o trigger do 2a)
-- Esperado: 1 registo com novo_preco NULL
DELETE FROM CONTRATO WHERE id_contrato = 12026866;

SELECT id_contrato, preco_antigo, novo_preco,
       TO_CHAR(data_alteracao, 'DD-MM-YYYY HH24:MI:SS') AS data_alteracao
FROM REGISTA_ALTERACOES_PRECOS;
ROLLBACK;

-- Confirmar o ROLLBACK
-- Esperado: 1 (o contrato voltou)
SELECT COUNT(*) FROM CONTRATO WHERE id_contrato = 12026866;











