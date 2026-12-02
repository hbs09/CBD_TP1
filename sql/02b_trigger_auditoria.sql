CREATE OR REPLACE TRIGGER AuditaPrecosContratos
AFTER UPDATE OF preco_contratual OR DELETE ON CONTRATO
FOR EACH ROW
BEGIN
    IF UPDATING THEN
        IF :OLD.preco_contratual <> :NEW.preco_contratual THEN
            INSERT INTO REGISTA_ALTERACOES_PRECOS
                (id_contrato, objeto, preco_antigo, novo_preco, data_alteracao)
            VALUES
                (:OLD.id_contrato, :OLD.objeto, :OLD.preco_contratual,
                 :NEW.preco_contratual, SYSDATE);
        END IF;
    ELSIF DELETING THEN
        INSERT INTO REGISTA_ALTERACOES_PRECOS
            (id_contrato, objeto, preco_antigo, novo_preco, data_alteracao)
        VALUES
            (:OLD.id_contrato, :OLD.objeto, :OLD.preco_contratual,
             NULL, SYSDATE);
    END IF;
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