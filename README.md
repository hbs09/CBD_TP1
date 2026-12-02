# CBD_TP1 — Complementos de Bases de Dados

Trabalho Prático 1 · PL/SQL sobre contratos públicos portugueses (2026)

- **Entrega:** Moodle, até **4/dez às 23:59**
- **Prazo interno do grupo:** **2/dez** — tudo no repositório e testado
- **Enunciado:** [`enunciado/TP1_CBD_FREQ.pdf`](enunciado/TP1_CBD_FREQ.pdf)
- **Dicionário de dados:** [`enunciado/Dicionario_Dados_Contratos.pdf`](enunciado/Dicionario_Dados_Contratos.pdf)
- **Base de dados (só leitura):** `C##_TP1_2627.<tabela>`

> 👉 **Novo no projeto? Começa por [PRIMEIROS_PASSOS.md](PRIMEIROS_PASSOS.md)** — clonar o repositório, onde estão as tabelas, como correr o código e o setup.

---

## Divisão de tarefas

> ⚠️ **Decisão do grupo (2/dez): o Ex. 3 não será entregue.** A entrega tem o setup e os Ex. 1a, 1b, 2a e 2b.

| Quem | Tarefas | Ficheiros | Estado |
|---|---|---|---|
| **Henrique** (organizador) | Setup + Ex. 2a + junção final | `00_setup.sql`, `02a_trigger_total.sql` | ✅ setup e 2a |
| **David** | Ex. 1a + Ex. 1b | `01a_resumo_entidade.sql`, `01b_procura_contratos.sql` | ✅ |
| **Eduardo** | Ex. 2b | `02b_trigger_auditoria.sql` | ⚠️ falta a correção (ver abaixo) |

---

## Calendário final

| Data | O quê |
|---|---|
| **Qua 2/dez** | Setup final (sem Ex. 3) no repo · correção do 2b |
| **Qui 3/dez** | **Junção** num único `.sql` + teste completo · revisão cruzada |
| **Sex 4/dez** | **Entregar no Moodle (de manhã, não às 23:58)** |

---

## Tarefas

### Setup · Henrique ✅
- [x] `DROP` das tabelas do grupo (o script pode correr várias vezes)
- [x] Cópias de `CONTRATO` e `PROCEDIMENTO` com PK e FK
- [x] `total_contratos` em `PROCEDIMENTO`, inicializado com a contagem real
- [x] `RESULTADO_LOCALIZACAO` e `REGISTA_ALTERACOES_PRECOS`

### Ex. 1a — `Resumo_Entidade` · David ✅
### Ex. 1b — `Procura_Contratos_Concelho` · David ✅
- [ ] Confirmar que nenhuma `LOCAL_EXECUCAO.descricao` tem mais de 3 partes ou vírgula sem espaço

### Ex. 2a — `ActualizaTotalContratos` · Henrique ✅
- [x] 3 triggers (INSERT, `_DEL`, `_UPD` com `WHEN`) + testes

### Ex. 2b — `AuditaPrecosContratos` · Eduardo ⚠️
- [x] Lógica e testes
- [ ] Trocar `IF UPDATING / ELSIF DELETING` (não está nos slides) por `IF :NEW.id_contrato IS NULL` (DELETE) / `ELSIF :OLD.preco_contratual <> :NEW.preco_contratual` (UPDATE)
- [ ] Cabeçalho do grupo, `SET SERVEROUTPUT ON;` e `-- Esperado:` em cada teste

### Final — Henrique (com revisão de todos)
- [ ] Juntar num único `.sql`, pela ordem: setup → 1a → 1b → 2a → 2b
- [ ] Correr o ficheiro final de ponta a ponta (F5) e confirmar todos os `Esperado`
- [ ] Nome: `TP1_HenriqueNum_DavidNum_EduardoNum_INF.sql` (ou `_IM.sql`) — trocar `Num` pelos números de aluno
- [ ] Entregar no Moodle

---

## Regras do enunciado a não esquecer
- Só contam elementos de PL/SQL dados nas aulas — **outros não são considerados**
- O `.sql` entregue tem de incluir criação/remoção de tabelas, os dados de teste e o código de teste
- Requer nota mínima na componente teórico-prática

## Convenções do grupo
- Cada ficheiro começa com um cabeçalho: exercício, autor, descrição
- Testes no fim de cada ficheiro, numa secção `-- TESTES`, com comentário do resultado esperado
- `SET SERVEROUTPUT ON` no início de cada ficheiro que usa `DBMS_OUTPUT`
- Ex. 1 lê de `C##_TP1_2627.<tabela>`; Ex. 2 e 3 escrevem nas **cópias** criadas pelo setup
- Quando tiverem dúvidas sobre o que é "dado nas aulas", ver as fichas `CBD_pcap21` a `CBD_pcap24`

---

## Estrutura do repositório

```
CBD_TP1/
├── README.md
├── PRIMEIROS_PASSOS.md            guia de arranque (repositório, tabelas, SQL Developer)
├── CLAUDE.md                      regras partilhadas para os assistentes (Claude)
├── contexto/                      contexto de cada pessoa para o seu Claude
├── planos/                        plano de cada pessoa
├── enunciado/                     PDFs do enunciado e dicionário de dados
├── sql/
│   ├── 00_setup.sql               Henrique
│   ├── 01a_resumo_entidade.sql    David
│   ├── 01b_procura_contratos.sql  David
│   ├── 02a_trigger_total.sql      Henrique
│   └── 02b_trigger_auditoria.sql  Eduardo
└── entrega/                       ficheiro final para o Moodle
```

## Usar o Claude no trabalho

Para os três Claudes seguirem as mesmas regras (professor, PL/SQL permitido, convenções, commits):

- **Claude Code** (na pasta do repositório): o `CLAUDE.md` é lido automaticamente. No início, diz-lhe *"Sou o David, lê `contexto/David.md` e `planos/David.md`"*.
- **claude.ai** (chat): cria um Projeto e adiciona `CLAUDE.md`, `contexto/<Nome>.md`, `planos/<Nome>.md` e os dois PDFs do enunciado.

Quando o `CLAUDE.md` ou o teu `contexto/` mudar, atualiza-o no teu Projeto.

**Mensagens de commit:** `[ex] tipo: descrição` — ex. `[1a] feat: cursor de entidades com INSTR`. Tipos: `feat`, `fix`, `test`, `refactor`, `docs` (detalhes no `CLAUDE.md`, secção 7).

## Como trabalhar (GitHub Desktop + SQL Developer)

1. **Fetch / Pull origin** no GitHub Desktop antes de começar
2. Abrir o teu ficheiro no SQL Developer (**File → Open**), editar, correr, **Ctrl+S**
3. No GitHub Desktop: escrever mensagem → **Commit to main** → **Push origin**

**Regras:**
- Cada pessoa só edita os **seus** ficheiros — assim não há conflitos
- O Git não sincroniza a base de dados: depois de um pull, corre no SQL Developer o código novo para ele existir no teu utilizador Oracle
- Cada pessoa corre o `00_setup.sql` no seu utilizador (e volta a correr quando o setup mudar)
- Nunca guardar passwords nos ficheiros
