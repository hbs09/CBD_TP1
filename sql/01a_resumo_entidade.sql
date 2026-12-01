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
        ORDER BY id_entidade;
BEGIN
    FOR r_entidade IN c_entidades LOOP
        DBMS_OUTPUT.PUT_LINE('Entidade: ' || r_entidade.designacao);
        DBMS_OUTPUT.PUT_LINE('ID: ' || r_entidade.id_entidade ||
                             ' | Identificador fiscal: ' ||
                             NVL(r_entidade.identificador_fiscal, '-'));
    END LOOP;
END;
/