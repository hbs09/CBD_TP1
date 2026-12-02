-- =============================================================
-- TP1 CBD · Ex. 1a — Resumo_Entidade
-- Autor: David
-- Descrição: mostra, para cada entidade cujo nome contém o texto
--            pesquisado, o nº e valor dos contratos por papel
-- Depende de: C##_TP1_2627.ENTIDADE, CONTRATO_ENTIDADE, CONTRATO
-- =============================================================
SET SERVEROUTPUT ON;

CREATE OR REPLACE PROCEDURE Resumo_Entidade (p_nome IN VARCHAR2) IS
    -- Entidades cujo nome contém p_nome (sem distinguir maiúsculas)
    CURSOR c_entidades IS
        SELECT id_entidade, designacao, identificador_fiscal
        FROM C##_TP1_2627.ENTIDADE
        WHERE INSTR(UPPER(designacao), UPPER(p_nome)) > 0
        ORDER BY designacao;

    v_total       NUMBER;   -- contratos distintos
    v_n_adj       NUMBER;   -- nº como adjudicante
    v_valor_adj   NUMBER;   -- valor como adjudicante
    v_n_atario    NUMBER;   -- nº como adjudicatário
    v_valor_atario NUMBER;  -- valor como adjudicatário
    v_encontradas NUMBER := 0;  -- nº de entidades encontradas
BEGIN
    FOR r_entidade IN c_entidades LOOP
        -- Total de contratos distintos (a entidade pode repetir-se no mesmo contrato)
        v_encontradas := v_encontradas + 1;
        SELECT COUNT(DISTINCT id_contrato)
        INTO v_total
        FROM C##_TP1_2627.CONTRATO_ENTIDADE
        WHERE id_entidade = r_entidade.id_entidade;

        -- Como ADJUDICANTE (IN evita somar o mesmo contrato duas vezes)
        SELECT COUNT(*), NVL(SUM(preco_contratual), 0)
        INTO v_n_adj, v_valor_adj
        FROM C##_TP1_2627.CONTRATO
        WHERE id_contrato IN (SELECT id_contrato
                              FROM C##_TP1_2627.CONTRATO_ENTIDADE
                              WHERE id_entidade = r_entidade.id_entidade
                              AND papel = 'ADJUDICANTE');

        -- Como ADJUDICATARIO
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

-- Teste 2: minúsculas (INSTR + UPPER ignoram maiúsculas)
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