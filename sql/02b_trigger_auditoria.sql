-- Ex. 2b - AuditaPrecosContratos
-- Regista alterações de preço e remoções de contratos em REGISTA_ALTERACOES_PRECOS

SET SERVEROUTPUT ON;

-- UPDATE: só regista se o preço mudou efetivamente
CREATE OR REPLACE TRIGGER AuditaPrecosContratos
AFTER UPDATE OF preco_contratual ON CONTRATO
FOR EACH ROW
WHEN (OLD.preco_contratual <> NEW.preco_contratual)
BEGIN
    INSERT INTO REGISTA_ALTERACOES_PRECOS
        (id_contrato, objeto, preco_antigo, novo_preco, data_alteracao)
    VALUES
        (:OLD.id_contrato, :OLD.objeto, :OLD.preco_contratual,
         :NEW.preco_contratual, SYSDATE);
END;
/

-- DELETE: regista os valores anteriores, com novo_preco NULL
CREATE OR REPLACE TRIGGER AuditaPrecosContratos_DEL
AFTER DELETE ON CONTRATO
FOR EACH ROW
BEGIN
    INSERT INTO REGISTA_ALTERACOES_PRECOS
        (id_contrato, objeto, preco_antigo, novo_preco, data_alteracao)
    VALUES
        (:OLD.id_contrato, :OLD.objeto, :OLD.preco_contratual,
         NULL, SYSDATE);
END;
/

-- TESTES (contrato 12026866, preço 120310)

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