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

-- TESTE 1
SELECT id_contrato, objeto, preco_contratual
FROM CONTRATO
FETCH FIRST 1 ROWS ONLY;

UPDATE CONTRATO
SET preco_contratual = preco_contratual + 100
WHERE id_contrato = 12026866;

SELECT * FROM REGISTA_ALTERACOES_PRECOS;
ROLLBACK;

-- TESTE 2

UPDATE CONTRATO 
SET preco_contratual = preco_contratual
WHERE id_contrato = 12026866;


SELECT * FROM REGISTA_ALTERACOES_PRECOS;
ROLLBACK;

--TESTE 3

UPDATE CONTRATO
SET objeto = objeto || '(teste)'
WHERE id_contrato = 12026866;


SELECT * FROM REGISTA_ALTERACOES_PRECOS;
ROLLBACK;

--TESTE 4

DELETE FROM CONTRATO
WHERE id_contrato = 12026866;

SELECT * FROM REGISTA_ALTERACOES_PRECOS;
ROLLBACK;


-- CONFRIMAR O ROLLBACK

SELECT COUNT(*) FROM CONTRATO WHERE id_contrato = 12026866;