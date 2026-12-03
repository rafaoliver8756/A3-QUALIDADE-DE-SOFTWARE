# Modelo Relacional (3FN) — EquipCheck Mini

## Tabelas

### `cargo`

| Coluna | Tipo | Restrições |
|---|---|---|
| `id_cargo` | `TINYINT UNSIGNED` | **PK**, `AUTO_INCREMENT` |
| `nome` | `ENUM('Cadastrador','Inspetor','Aprovador')` | `NOT NULL`, `UNIQUE` |
| `senha` | `CHAR(64)` | `NOT NULL`, hash SHA-256 |

### `usuario`

| Coluna | Tipo | Restrições |
|---|---|---|
| `id_usuario` | `INT UNSIGNED` | **PK**, `AUTO_INCREMENT` |
| `nome` | `VARCHAR(100)` | `NOT NULL`, `CHECK` não vazio |
| `email` | `VARCHAR(120)` | `NOT NULL`, `UNIQUE`, `CHECK` não vazio |
| `senha` | `CHAR(64)` | `NOT NULL`, hash SHA-256 |
| `ativo` | `TINYINT` | `NOT NULL`, padrão 1 |
| `id_cargo` | `TINYINT UNSIGNED` | **FK** para `cargo`, `NOT NULL`, `RESTRICT` |
| `cadastrado_em` | `TIMESTAMP` | `NOT NULL`, padrão data e hora atual |

### `equipamento`

| Coluna | Tipo | Restrições |
|---|---|---|
| `id_equipamento` | `VARCHAR(20)` | **PK**, `CHECK` formato `EQP-NNN` |
| `versao_firmware` | `VARCHAR(30)` | `NOT NULL`, `CHECK` não vazio |
| `versao_software` | `VARCHAR(30)` | `NOT NULL`, `CHECK` não vazio |
| `status` | `ENUM('Apto','Bloqueado')` | `NOT NULL`, padrão `'Bloqueado'` |
| `id_cadastrador` | `INT UNSIGNED` | **FK** para `usuario`, `NOT NULL`, `RESTRICT`; cargo `Cadastrador` |
| `cadastrado_em` | `TIMESTAMP` | `NOT NULL`, padrão data e hora atual |
| `id_responsavel_alteracao` | `INT UNSIGNED` | **FK** para `usuario`, `NULL` (parâmetro da operação de alteração) |
| `justificativa_alteracao` | `TEXT` | `NULL` (parâmetro da operação de alteração) |

### `inspecao`

| Coluna | Tipo | Restrições |
|---|---|---|
| `id_inspecao` | `BIGINT UNSIGNED` | **PK**, `AUTO_INCREMENT` |
| `id_equipamento` | `VARCHAR(20)` | **FK** para `equipamento`, `NOT NULL`, `RESTRICT` |
| `medicao` | `DECIMAL(8,2)` | `NOT NULL` |
| `classificacao` | `ENUM('Apto','Bloqueado')` | coluna gerada `VIRTUAL` a partir de `medicao` |
| `aprovada` | `TINYINT` | `NOT NULL`, padrão 0 |
| `id_inspetor` | `INT UNSIGNED` | **FK** para `usuario`, `NOT NULL`, `RESTRICT`; cargo `Inspetor` |
| `id_aprovador` | `INT UNSIGNED` | **FK** para `usuario`, `NULL`; preenchido na aprovação; cargo `Aprovador` (RF08) |
| `observacao` | `TEXT` | `NULL` |
| `versao_firmware` | `VARCHAR(30)` | `NOT NULL`, preenchida por trigger, `CHECK` não vazio |
| `versao_software` | `VARCHAR(30)` | `NOT NULL`, preenchida por trigger, `CHECK` não vazio |
| `data_hora` | `TIMESTAMP(6)` | `NOT NULL`, padrão data e hora atual |
| `id_responsavel_alteracao` | `INT UNSIGNED` | **FK** para `usuario`, `NULL` (parâmetro da operação de alteração) |
| `justificativa_alteracao` | `TEXT` | `NULL` (parâmetro da operação de alteração) |

### `historico_equipamento`

| Coluna | Tipo | Restrições |
|---|---|---|
| `id_historico` | `BIGINT UNSIGNED` | **PK**, `AUTO_INCREMENT` |
| `id_equipamento` | `VARCHAR(20)` | **FK** para `equipamento`, `NOT NULL`, `RESTRICT` |
| `firmware_anterior`, `software_anterior` | `VARCHAR(30)` | `NULL` (nulos no cadastro inicial) |
| `firmware_novo`, `software_novo` | `VARCHAR(30)` | `NOT NULL` |
| `id_usuario` | `INT UNSIGNED` | **FK** para `usuario`, `NOT NULL`, `RESTRICT` |
| `justificativa` | `TEXT` | `NOT NULL` |
| `data_hora` | `TIMESTAMP(6)` | `NOT NULL`, padrão data e hora atual |

### `historico_inspecao`

| Coluna | Tipo | Restrições |
|---|---|---|
| `id_historico` | `BIGINT UNSIGNED` | **PK**, `AUTO_INCREMENT` |
| `id_inspecao` | `BIGINT UNSIGNED` | **FK** para `inspecao`, `NOT NULL`, `RESTRICT` |
| `medicao_anterior`, `medicao_nova` | `DECIMAL(8,2)` | `NOT NULL` |
| `aprovada_anterior`, `aprovada_nova` | `TINYINT` | `NOT NULL` |
| `observacao_nova` | `TEXT` | `NULL` |
| `id_usuario` | `INT UNSIGNED` | **FK** para `usuario`, `NOT NULL`, `RESTRICT` |
| `justificativa` | `TEXT` | `NOT NULL` |
| `data_hora` | `TIMESTAMP(6)` | `NOT NULL`, padrão data e hora atual |

## Chaves estrangeiras

| Tabela filha | Coluna | Tabela pai | Ação em `UPDATE` / `DELETE` |
|---|---|---|---|
| `usuario` | `id_cargo` | `cargo` | `RESTRICT` / `RESTRICT` |
| `equipamento` | `id_cadastrador` | `usuario` | `RESTRICT` / `RESTRICT` |
| `equipamento` | `id_responsavel_alteracao` | `usuario` | `RESTRICT` / `RESTRICT` |
| `inspecao` | `id_equipamento` | `equipamento` | `RESTRICT` / `RESTRICT` |
| `inspecao` | `id_inspetor` | `usuario` | `RESTRICT` / `RESTRICT` |
| `inspecao` | `id_aprovador` | `usuario` | `RESTRICT` / `RESTRICT` |
| `inspecao` | `id_responsavel_alteracao` | `usuario` | `RESTRICT` / `RESTRICT` |
| `historico_equipamento` | `id_equipamento` | `equipamento` | `RESTRICT` / `RESTRICT` |
| `historico_equipamento` | `id_usuario` | `usuario` | `RESTRICT` / `RESTRICT` |
| `historico_inspecao` | `id_inspecao` | `inspecao` | `RESTRICT` / `RESTRICT` |
| `historico_inspecao` | `id_usuario` | `usuario` | `RESTRICT` / `RESTRICT` |

## Objetos programáveis

| Objeto | Função | Requisito |
|---|---|---|
| `trg_equip_bi` | Somente `Cadastrador` cadastra equipamentos | RF07 |
| `trg_equip_ai` | Registra o cadastro inicial em `historico_equipamento` | RF06 |
| `trg_equip_bu` | Somente `Cadastrador` altera versões; exige justificativa | RF05, RF07 |
| `trg_equip_au` | Grava a mudança de versão em `historico_equipamento` | RF06 |
| `trg_insp_bi` | Somente `Inspetor` registra inspeções; copia as versões vigentes | RF06, RF07 |
| `trg_insp_ai` | Atualiza o status do equipamento após uma inspeção | RF03, RF04 |
| `trg_insp_bu` | Somente `Aprovador` corrige ou aprova; limita colunas alteráveis e exige justificativa | RF05, RF07, RF08 |
| `trg_insp_au` | Grava a correção em `historico_inspecao` e reavalia o status | RF04, RF06 |
| `trg_equip_bd`, `trg_insp_bd` | Bloqueiam `DELETE` em `equipamento` e `inspecao` | RF06 |
| `trg_hist_equip_bu/bd`, `trg_hist_insp_bu/bd` | Tornam os históricos somente inserção | RF06 |
| `v_status_atual_equipamento` (view) | Status atual de cada equipamento com a última inspeção, inspetor e aprovador com cargos | RF03, RF04, RF07, RF08 |

## Diagrama

O arquivo `docs/modelo-relacional.png` contém o diagrama visual do modelo relacional.

## Ordem de execução dos scripts

1. `sql/01-create-database.sql`
2. `sql/02-create-tables.sql`
3. `sql/03-triggers-views.sql`
4. `sql/04-inserts.sql`
5. `sql/05-queries.sql`
6. `sql/06-testes-regras.sql`
