# Ex. 3 — Monitorização de ajustes diretos

> ❌ **CANCELADO (2/dez).** O grupo decidiu não entregar o Ex. 3. Este ficheiro fica só como histórico — não seguir.

> **Atualização 2/dez:** nome do pacote = `PKG_MONITORIZACAO`; `Gerar_Alertas` **sem parâmetros**; o pacote lê das **cópias**. Guia detalhado do 3a: [`Guia_3a_Eduardo.md`](Guia_3a_Eduardo.md).

> Ideia aprovada pelos três. Este ficheiro explica **o problema**, **a solução** e **quem faz o quê**.
> Prazo: tudo no repositório e testado até **3/dez à noite** · entrega **4/dez de manhã**.

---

## 1. O que o professor pede

> **3)** Para a resolução deste exercício, podem acrescentar novas tabelas/relacionamentos (desde que não alteram as condições iniciais propostas)
> a) Crie um procedimento, ou uma função ou um pacote da autoria do grupo;
> b) Crie um trigger de autoria do grupo;
> **Na questão 3) a complexidade será valorizada!**
>
> *(Entrega)* no caso do Ex.3, devem explicar resumidamente o que se pretende com cada proposta do grupo.

---

## 2. O problema (em linguagem simples)

Quando uma entidade pública (câmara, hospital, escola…) compra algo, tem de seguir um **procedimento**. O mais simples é o **ajuste direto**: a entidade escolhe diretamente a empresa, **sem concorrência**.

Para evitar favorecimentos, a lei (art. 113.º, n.º 2 do Código dos Contratos Públicos) limita isto: uma entidade **não pode continuar a contratar a mesma empresa por ajuste direto** se, no **ano em curso e nos dois anteriores**, já lhe adjudicou por ajuste direto contratos que **somados** atingem o limite:

| Tipo de contrato | Limite acumulado (3 anos) |
|---|---|
| Bens e serviços | 20 000 € |
| Obras | 30 000 € |

*(Valores em vigor até 30/set/2026 — a maioria dos dados é anterior. Ficam numa tabela, por isso podem ser alterados sem mexer no código.)*

### Os nossos dados mostram que isto acontece mesmo

- **2130 dos 4999 contratos** são ajuste direto — é o procedimento mais usado.
- Há pares entidade → empresa com muitas repetições. Exemplo: entidade **3347** contratou a empresa **1399** **13 vezes**, num total de **277 518,37 €**.

---

## 3. A solução

Um sistema que **deteta e regista automaticamente** os pares entidade → empresa que ultrapassam o limite.

```
   CONTRATO_ENTIDADE  ──(nova adjudicação)──►  TRIGGER (3b)
                                                  │ chama
                                                  ▼
                                    PKG_MONITORIZACAO (3a)
                                    • calcula o acumulado
                                    • compara com PARAMETRO_LIMITE
                                    • regista em ALERTA_AJUSTE_DIRETO
```

### Tabelas novas (Henrique, no `00_setup.sql`)

| Tabela | Para quê | Colunas |
|---|---|---|
| `PARAMETRO_LIMITE` | limites configuráveis | `grupo` (PK: `'BENS_SERVICOS'` / `'OBRAS'`), `valor_limite`, `anos_janela` (3) |
| `ALERTA_AJUSTE_DIRETO` | casos detetados | `id_alerta` (PK, sequência `SEQ_ALERTA`), `id_adjudicante`, `id_adjudicatario`, `grupo`, `ano`, `valor_acumulado`, `valor_limite`, `data_alerta` |
| `CONTRATO_ENTIDADE` (cópia) | o trigger fica aqui; os testes inserem aqui | igual à original + PK/FK |
| `CONTRATO_TIPO_CONTRATO` (cópia) | testes precisam de dar tipo a contratos novos | igual à original + PK/FK |

> O pacote lê das **nossas cópias** (`CONTRATO`, `CONTRATO_ENTIDADE`, `PROCEDIMENTO`, `CONTRATO_TIPO_CONTRATO`) para os testes verem os dados inseridos. `TIPO_PROCEDIMENTO` e `ENTIDADE` lêem-se do professor (`C##_TP1_2627.`).

### 3a — Pacote `PKG_MONITORIZACAO` (Eduardo)

**Especificação proposta** (o que o trigger do Henrique vai usar — combinar antes de mudar):

| Subprograma | Tipo | O que faz |
|---|---|---|
| `e_parametro_invalido` | exceção pública | lançada quando o grupo não existe ou os parâmetros são inválidos |
| `Ler_Parametros(p_grupo, p_limite OUT, p_anos OUT)` | procedimento **privado** | lê limite e janela de `PARAMETRO_LIMITE`; lança `e_parametro_invalido` se o grupo não existir |
| `Grupo_Contrato(p_id_contrato)` | função pública | `'OBRAS'` se algum tipo do contrato for de obras (tipos 2 e 7), senão `'BENS_SERVICOS'` |
| `Valor_Acumulado(p_id_adjudicante, p_id_adjudicatario, p_grupo, p_ano)` | função pública | soma dos ajustes diretos do par, nesse grupo, entre `p_ano − 2` e `p_ano` |
| `Relatorio_Concentracao(p_id_adjudicante)` | procedimento público | lista (`DBMS_OUTPUT`) as empresas contratadas por ajuste direto por essa entidade: nº de contratos, valor e % do total |
| `Gerar_Alertas` | procedimento público | percorre os pares com um cursor; para os que passam o limite, insere em `ALERTA_AJUSTE_DIRETO` **sem duplicar** alertas já existentes |

O que isto mostra ao professor (complexidade): especificação + corpo, subprograma privado, cursores (com parâmetros), exceção definida pelo utilizador, joins entre várias tabelas.

### 3b — Trigger (Henrique)

```
AFTER INSERT OR UPDATE ON CONTRATO_ENTIDADE   (por instrução, sem FOR EACH ROW)
→ chama PKG_MONITORIZACAO.Gerar_Alertas
```

**Porquê por instrução:** um trigger de linha na `CONTRATO_ENTIDADE` precisaria de ler a própria `CONTRATO_ENTIDADE` → erro de **tabela mutante** (`ORA-04091`). O trigger por instrução pode consultá-la sem erro. A solução do professor para a mutação (`PRAGMA AUTONOMOUS_TRANSACTION`) tem problemas que ele próprio refere nos slides, por isso evitamo-la por desenho.

---

## 4. Decisões (vão em comentário `-- Assumimos que...` no código)

1. **Ajuste direto** = tipos de procedimento cuja designação contém "AJUSTE DIRETO" (`INSTR(UPPER(designacao), 'AJUSTE DIRETO') > 0`) → tipos 1 e 2.
2. **Contrato com vários tipos:** se algum for de obras, conta como `'OBRAS'`.
3. **Ano do contrato:** ano da `data_publicacao` (a `data_celebracao` pode ser NULL).
4. **Consórcios** (vários adjudicatários no mesmo contrato): o valor conta para cada um.
5. **Limites:** os de antes de 1/out/2026, guardados em `PARAMETRO_LIMITE`.

---

## 5. Testes previstos

| Teste | Esperado |
|---|---|
| `Relatorio_Concentracao(3347)` | empresa 1399 no topo (13 contratos) |
| `Valor_Acumulado(3347, 1399, ...)` | valor alto, acima do limite |
| `Gerar_Alertas` | cria alertas, incluindo o par 3347 → 1399 |
| `Gerar_Alertas` duas vezes | não duplica alertas |
| grupo inválido | dispara `e_parametro_invalido` |
| inserir adjudicatário novo em `CONTRATO_ENTIDADE` | o trigger corre e os alertas atualizam |

---

## 6. Quem faz o quê e quando

| Quando | Henrique | Eduardo | David |
|---|---|---|---|
| **2/dez (hoje)** | tabelas do Ex. 3 no setup + push | rever esta especificação e confirmar | 2b, se o Eduardo ainda não o tiver feito |
| **3/dez** | trigger 3b + testes · junção final + teste completo | corpo do pacote 3a + testes + explicação no topo do `03a` | revisão cruzada |
| **4/dez (manhã)** | **entrega no Moodle** | | |

**Ficheiros:** `sql/03a_pacote_grupo.sql` (Eduardo) · `sql/03b_trigger_grupo.sql` (Henrique) · tabelas em `sql/00_setup.sql` (Henrique).

> Se mudares algum nome ou parâmetro da especificação, **avisa o Henrique antes** — o trigger depende dela.
