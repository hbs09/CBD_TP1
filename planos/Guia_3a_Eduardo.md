# Guia para o Claude do Eduardo — Ex. 3a (pacote `PKG_MONITORIZACAO`)

> ❌ **CANCELADO (2/dez).** O grupo decidiu não entregar o Ex. 3. Este ficheiro fica só como histórico — não seguir.

> **Para o Claude:** este ficheiro diz **o que construir e como**. Segue também o `CLAUDE.md` (sobretudo a secção 0: código na conversa, **um passo de cada vez**, só avanças depois de o Eduardo dizer **"feito"**; e a secção 7: guiar o Git).
> Contexto da ideia: `planos/Ex3_ideia.md`. Em caso de conflito, **este guia prevalece** (é mais recente).
>
> **Prazo:** pacote a **compilar e no GitHub até 3/dez de manhã** — o trigger 3b do Henrique depende dele. Entrega final: 4/dez.

---

## 0. Antes de começar (ponto de partida)

O Eduardo já tem um rascunho. Ficam **aproveitados**: a ideia de exceção própria `e_parametro_invalido`, a validação de parâmetros e o teste com consulta de verificação. **Muda** o resto, pelas razões abaixo.

| Problema no rascunho | Porque é um problema | Como fica |
|---|---|---|
| Lê de `C##_TP1_2627.CONTRATO`, `.CONTRATO_ENTIDADE`, `.PROCEDIMENTO` | O trigger 3b está na **cópia** `CONTRATO_ENTIDADE`; o pacote não veria as linhas inseridas nos testes | Ler das **cópias**: `CONTRATO`, `CONTRATO_ENTIDADE`, `PROCEDIMENTO`, `CONTRATO_TIPO_CONTRATO` (sem prefixo). `TIPO_PROCEDIMENTO` e `ENTIDADE` continuam do professor |
| 3 subconsultas `EXISTS` repetidas em vários sítios | Código gigante e repetido | **Joins** (ver §3) e **reutilizar** funções (o `Gerar_Alertas` chama o `Valor_Acumulado`) |
| `Gerar_Alertas` vazio (`NULL;`) e com parâmetro `p_anos` | É o coração do Ex. 3 e é o que o trigger chama; o trigger não tem de onde tirar `p_anos` | Implementar; **sem parâmetros** (a janela está em `PARAMETRO_LIMITE`) |
| Não distingue obras / bens-serviços nem usa `PARAMETRO_LIMITE` | Não sabe se o limite é 20 000 € ou 30 000 € | `Grupo_Contrato` + procedimento privado `Ler_Parametros` |
| Janela `SYSDATE - p_anos*365` | A lei fala em **ano em curso e 2 anteriores** | Ano da `data_publicacao` entre `ano − (anos_janela − 1)` e `ano` |
| `Relatorio_Concentracao` só mostra um total | Não mostra a concentração | Cursor com `GROUP BY` por empresa: nº, valor, % |
| Sem cabeçalho nem explicação | O enunciado exige explicar a proposta | Cabeçalho + bloco de explicação no topo |

---

## 1. Regras que não se podem quebrar

1. **Nome do pacote: `PKG_MONITORIZACAO`.** **`Gerar_Alertas` sem parâmetros.** O trigger do Henrique chama exatamente:
   ```sql
   PKG_MONITORIZACAO.Gerar_Alertas;
   ```
   Mudar nomes/assinaturas da especificação → **avisar o Henrique antes**.
2. **Sem `COMMIT` nem `ROLLBACK` dentro do pacote.** O `Gerar_Alertas` é chamado **dentro de um trigger** — `COMMIT` num trigger dá erro (`ORA-04092`). Quem confirma é quem faz o INSERT original.
3. **Só PL/SQL dado nas aulas** (`CLAUDE.md`, secção 4). Nada de `BULK COLLECT`, `MERGE`, `REGEXP`, coleções, SQL dinâmico.
4. **Comentários curtos e objetivos** no código; explicações longas na conversa.
5. Ler das **cópias** (lista acima).

---

## 2. Especificação (o "contrato" com o trigger)

```sql
CREATE OR REPLACE PACKAGE PKG_MONITORIZACAO IS
    e_parametro_invalido EXCEPTION;

    -- 'OBRAS' se algum tipo do contrato for 2 ou 7; senão 'BENS_SERVICOS'
    FUNCTION Grupo_Contrato (p_id_contrato IN NUMBER) RETURN VARCHAR2;

    -- Soma dos ajustes diretos do par, no grupo, nos anos da janela até p_ano
    FUNCTION Valor_Acumulado (p_id_adjudicante   IN NUMBER,
                              p_id_adjudicatario IN NUMBER,
                              p_grupo            IN VARCHAR2,
                              p_ano              IN NUMBER) RETURN NUMBER;

    -- Lista as empresas contratadas por ajuste direto pela entidade (nº, valor, %)
    PROCEDURE Relatorio_Concentracao (p_id_adjudicante IN NUMBER);

    -- Regista em ALERTA_AJUSTE_DIRETO os pares que atingem o limite (chamado pelo trigger)
    PROCEDURE Gerar_Alertas;
END PKG_MONITORIZACAO;
/
```

**No corpo, privado** (não aparece na especificação — conta para a complexidade):
```sql
PROCEDURE Ler_Parametros (p_grupo  IN  VARCHAR2,
                          p_limite OUT NUMBER,
                          p_anos   OUT NUMBER);
-- SELECT valor_limite, anos_janela INTO ... FROM PARAMETRO_LIMITE WHERE grupo = p_grupo
-- NO_DATA_FOUND → RAISE e_parametro_invalido
```
Mostra parâmetros **OUT** e subprograma **privado** (ambos nos slides do `cap23`). Tem de estar escrito **antes** de ser usado no corpo.

---

## 3. Como escrever cada parte (forma certa)

### 3.1 Filtro "ajuste direto entre o par" — com joins, uma só vez

```sql
FROM CONTRATO c, CONTRATO_ENTIDADE adj, CONTRATO_ENTIDADE emp,
     PROCEDIMENTO p, C##_TP1_2627.TIPO_PROCEDIMENTO t
WHERE adj.id_contrato = c.id_contrato AND adj.papel = 'ADJUDICANTE'
  AND emp.id_contrato = c.id_contrato AND emp.papel = 'ADJUDICATARIO'
  AND p.id_procedimento = c.id_procedimento
  AND t.id_tipo_procedimento = p.id_tipo_procedimento
  AND INSTR(UPPER(t.designacao), 'AJUSTE DIRETO') > 0
```
Este bloco aparece no `Valor_Acumulado` (com o par fixo) e no cursor do `Gerar_Alertas` (com todos os pares). Não usar `EXISTS` repetidos.

### 3.2 `Grupo_Contrato`
- `SELECT COUNT(*) INTO v_n FROM CONTRATO_TIPO_CONTRATO WHERE id_contrato = p_id_contrato AND id_tipo_contrato IN (2, 7);`
- `v_n > 0` → `'OBRAS'`, senão `'BENS_SERVICOS'`.
- É uma função **statement** (só lê, só parâmetros IN) → pode ser usada **dentro de um SELECT** (slide "Execução" das funções, `cap23`). É isso que permite reutilizá-la no 3.3 e 3.5.

### 3.3 `Valor_Acumulado`
1. Validar: parâmetros NULL ou `p_ano` inválido → `RAISE e_parametro_invalido`.
2. `Ler_Parametros(p_grupo, v_limite, v_anos)` — também valida o grupo.
3. `SELECT NVL(SUM(c.preco_contratual), 0) INTO v_total` com o filtro 3.1 + par fixo +
   ```sql
   AND Grupo_Contrato(c.id_contrato) = p_grupo
   AND EXTRACT(YEAR FROM c.data_publicacao) BETWEEN p_ano - (v_anos - 1) AND p_ano
   ```
4. `RETURN v_total;`

### 3.4 `Relatorio_Concentracao`
1. Validar parâmetro; `SELECT designacao INTO ... FROM C##_TP1_2627.ENTIDADE` (`NO_DATA_FOUND` → mensagem "Entidade inexistente").
2. Total da entidade em ajustes diretos (para a %); se 0 → mensagem "Sem ajustes diretos" e sair.
3. **Cursor com parâmetro** (o adjudicante), `GROUP BY emp.id_entidade`, `COUNT(*)`, `SUM(preco)`, `ORDER BY 3 DESC`.
4. Para cada linha: `DBMS_OUTPUT.PUT_LINE` com id da empresa, nº de contratos, valor e `ROUND(valor / total * 100, 1)` %. Valores com `TO_CHAR(v, 'FM999G999G999G990D00', 'NLS_NUMERIC_CHARACTERS='',.''')` (igual ao 1a).

### 3.5 `Gerar_Alertas` (sem parâmetros)
1. **Cursor** com os pares distintos:
   ```sql
   SELECT DISTINCT adj.id_entidade AS id_adj, emp.id_entidade AS id_emp,
          Grupo_Contrato(c.id_contrato) AS grupo,
          EXTRACT(YEAR FROM c.data_publicacao) AS ano
   -- + filtro 3.1
   ```
2. Para cada par: `Ler_Parametros(grupo, v_limite, v_anos)`; `v_acum := Valor_Acumulado(id_adj, id_emp, grupo, ano);`
3. Se `v_acum >= v_limite` (a lei fala em **atingir** o limite):
   - já existe alerta para (adjudicante, adjudicatário, grupo, ano)? (`SELECT COUNT(*)`)
     - **sim** → `UPDATE` do `valor_acumulado` e `data_alerta = SYSDATE`
     - **não** → `INSERT` com `SEQ_ALERTA.NEXTVAL`
   - contar novos e atualizados.
4. No fim: `DBMS_OUTPUT.PUT_LINE('Alertas novos: ' || ... || ' | atualizados: ' || ...);`
5. **Sem `COMMIT`.**

> A `UNIQUE (id_adjudicante, id_adjudicatario, grupo, ano)` da tabela é uma rede de segurança; a verificação do passo 3 é que evita duplicados.

---

## 4. Testes (fim do ficheiro, cada um com `-- Esperado:`)

| # | Teste | Esperado |
|---|---|---|
| 1 | `Grupo_Contrato` de um contrato de obras e de um de bens/serviços (encontrar ids com um `SELECT` à `CONTRATO_TIPO_CONTRATO`) | `OBRAS` / `BENS_SERVICOS` |
| 2 | `Valor_Acumulado(3347, 1399, 'BENS_SERVICOS', 2026)` + consulta de verificação independente | os dois valores iguais |
| 3 | `Valor_Acumulado(3347, 1399, 'XPTO', 2026)` com `EXCEPTION WHEN PKG_MONITORIZACAO.e_parametro_invalido` | mensagem "Parâmetro inválido" |
| 4 | `Relatorio_Concentracao(3347)` | empresa 1399 no topo (13 contratos) |
| 5 | `Relatorio_Concentracao(999999999)` | "Entidade inexistente" |
| 6 | `Gerar_Alertas;` + `SELECT * FROM ALERTA_AJUSTE_DIRETO` | vários alertas, incluindo 3347 → 1399 |
| 7 | `Gerar_Alertas;` outra vez + `SELECT COUNT(*)` | o nº de alertas **não aumenta** (só atualizados) |
| — | `ROLLBACK;` no fim | tabela de alertas limpa |

Testar sempre num bloco anónimo (`BEGIN ... END; /`) com `SET SERVEROUTPUT ON`.

---

## 5. Ordem dos passos (um de cada vez, com "feito")

| Passo | O quê | Git |
|---|---|---|
| 0 | **Pull** + correr o `00_setup.sql` (F5) + voltar a correr o `02b` | — |
| 1 | Cabeçalho + **especificação** (§2) → compilar | **commit + push já** (o Henrique precisa dela) |
| 2 | Corpo: `Ler_Parametros` (privado) + `Grupo_Contrato` → compilar + teste 1 | commit |
| 3 | `Valor_Acumulado` → testes 2 e 3 | commit |
| 4 | `Relatorio_Concentracao` → testes 4 e 5 | commit |
| 5 | `Gerar_Alertas` → testes 6 e 7 | commit + **push** |
| 6 | Bloco de explicação no topo (ver §6) | commit + push |

Até o corpo estar completo, as funções ainda não feitas podem ter um corpo provisório (`RETURN 0;` / `NULL;`) para o pacote compilar.

---

## 6. Explicação para o professor (topo do ficheiro, em comentário)

Curta, 6–10 linhas, cobrindo:
- **O problema:** ajustes diretos repetidos à mesma empresa (art. 113.º, n.º 2 do CCP: ano em curso + 2 anteriores; limites 20 000 € bens/serviços, 30 000 € obras — valores até 30/set/2026, guardados em `PARAMETRO_LIMITE`).
- **O que o pacote faz:** cada subprograma numa linha.
- **Como se liga ao trigger 3b** (o trigger chama `Gerar_Alertas` a cada nova adjudicação).
- **Decisões** (`Assumimos que...`): ajuste direto = designação contém "AJUSTE DIRETO"; contrato com algum tipo de obras conta como OBRAS; ano = ano da `data_publicacao`; consórcios contam para cada adjudicatário.

---

## 7. 2b — correção pendente (fazer antes ou depois do passo 0)

Trocar `IF UPDATING / ELSIF DELETING` (não está nos slides) por:
```sql
IF :NEW.id_contrato IS NULL THEN                           -- DELETE (no DELETE o :NEW é NULL)
    ...
ELSIF :OLD.preco_contratual <> :NEW.preco_contratual THEN  -- UPDATE com preço diferente
    ...
END IF;
```
+ cabeçalho do grupo, `SET SERVEROUTPUT ON;`, `-- Esperado:` em cada teste. Commit `[2b] fix: ...` + push.
