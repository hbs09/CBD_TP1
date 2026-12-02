-- =============================================================
-- TP1 CBD · Ex. 1b — Procura_Contratos_Concelho
-- Autor: David
-- Descrição: regista em RESULTADO_LOCALIZACAO os contratos executados
--            no distrito/concelho indicados; devolve 0 (encontrou) ou 1
-- Depende de: C##_TP1_2627.CONTRATO, CONTRATO_LOCAL_EXECUCAO,
--             LOCAL_EXECUCAO; RESULTADO_LOCALIZACAO (00_setup.sql)
-- Assumimos que: descricao = "Pais, Distrito, Concelho" com um espaço
--   depois de cada vírgula; descrições sem concelho são ignoradas;
--   a comparação ignora maiúsculas mas não acentos ("Braganca" ≠ "Bragança")
-- =============================================================
SET SERVEROUTPUT ON;

CREATE OR REPLACE FUNCTION Procura_Contratos_Concelho (p_distrito IN VARCHAR2,
                                                       p_concelho IN VARCHAR2)
RETURN NUMBER IS
    -- Contratos e os seus locais; só descrições com concelho (com 2.ª vírgula)
    CURSOR c_locais IS
        SELECT c.id_contrato, c.objeto, c.preco_contratual, l.descricao
        FROM C##_TP1_2627.CONTRATO c,
             C##_TP1_2627.CONTRATO_LOCAL_EXECUCAO cl,
             C##_TP1_2627.LOCAL_EXECUCAO l
        WHERE c.id_contrato = cl.id_contrato
        AND cl.id_local_execucao = l.id_local_execucao
        AND INSTR(l.descricao, ',', 1, 2) > 0;

    v_virg1     NUMBER;          -- posição da 1.ª vírgula
    v_virg2     NUMBER;          -- posição da 2.ª vírgula
    v_pais      VARCHAR2(4000);
    v_distrito  VARCHAR2(4000);
    v_concelho  VARCHAR2(4000);
    v_existe    NUMBER;          -- contrato já registado?
    v_inseridos NUMBER := 0;
BEGIN
    DELETE FROM RESULTADO_LOCALIZACAO;

    FOR r_local IN c_locais LOOP
        -- Separar "Pais, Distrito, Concelho" (+2 salta a vírgula e o espaço)
        v_virg1    := INSTR(r_local.descricao, ',', 1, 1);
        v_virg2    := INSTR(r_local.descricao, ',', 1, 2);
        v_pais     := SUBSTR(r_local.descricao, 1, v_virg1 - 1);
        v_distrito := SUBSTR(r_local.descricao, v_virg1 + 2, v_virg2 - v_virg1 - 2);
        v_concelho := SUBSTR(r_local.descricao, v_virg2 + 2);

        IF UPPER(v_distrito) = UPPER(p_distrito)
           AND UPPER(v_concelho) = UPPER(p_concelho) THEN
            -- Não registar o mesmo contrato duas vezes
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
        ROLLBACK;   -- não deixar a tabela a meio
        RETURN 1;
END;
/

-- =============================================================
-- TESTES
-- =============================================================

-- Teste 1: caso do enunciado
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