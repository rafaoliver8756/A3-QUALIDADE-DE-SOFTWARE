# Dicionário de Dados — EquipCheck Mini

Descrição de cada coluna do banco `equipcheck`. Este documento é um bônus de inovação conforme as orientações do trabalho.

## `cargo`

| Coluna | Descrição | Regra |
|---|---|---|
| `id_cargo` | Identificador do cargo | Gerado automaticamente |
| `nome` | Nome do cargo | `Cadastrador`, `Inspetor` ou `Aprovador`; único |
| `senha` | Senha padrão do perfil (demonstração) | Hash SHA-256 |

## `usuario`

| Coluna | Descrição | Regra |
|---|---|---|
| `id_usuario` | Identificador do usuário | Gerado automaticamente |
| `nome` | Nome do usuário | Obrigatório, não vazio |
| `email` | E-mail usado no login | Único, não vazio |
| `senha` | Senha individual | Hash SHA-256 |
| `ativo` | Usuário ativo ou desativado | 0 ou 1 |
| `id_cargo` | Cargo do usuário | Deve existir em `cargo` |
| `cadastrado_em` | Data e hora da criação | Preenchida automaticamente |

## `equipamento`

| Coluna | Descrição | Regra |
|---|---|---|
| `id_equipamento` | Identificador único do equipamento | Formato `EQP-NNN` (3 ou mais dígitos) |
| `versao_firmware` | Versão atual do firmware | Obrigatória, não vazia |
| `versao_software` | Versão atual do aplicativo de configuração | Obrigatória, não vazia |
| `status` | Condição de liberação atual | `Apto` ou `Bloqueado`; nasce `Bloqueado`; mantido por triggers (RF04) |
| `id_cadastrador` | Quem cadastrou o equipamento | Deve existir em `usuario` com cargo `Cadastrador` (RF07) |
| `cadastrado_em` | Data e hora do cadastro | Preenchida automaticamente |
| `id_responsavel_alteracao` | Responsável pela última alteração de versão | Obrigatório ao alterar versões; cargo `Cadastrador` (RF05, RF07) |
| `justificativa_alteracao` | Justificativa da última alteração de versão | Mínimo de 10 caracteres e diferente da anterior (RF05) |

## `inspecao`

| Coluna | Descrição | Regra |
|---|---|---|
| `id_inspecao` | Identificador da inspeção | Gerado automaticamente |
| `id_equipamento` | Equipamento inspecionado | Deve existir em `equipamento` |
| `medicao` | Medição numérica da inspeção | Decimal com 2 casas; faixa válida de 10.00 a 20.00 (RF02) |
| `classificacao` | Resultado da medição | Calculada: `Apto` de 10.00 a 20.00 (inclusive), senão `Bloqueado` (RF03) |
| `aprovada` | Indica se a inspeção foi aprovada | 0 (não) ou 1 (sim); só uma inspeção aprovada e dentro da faixa libera o equipamento (RF04) |
| `id_inspetor` | Quem realizou a inspeção | Deve existir em `usuario` com cargo `Inspetor`; não pode ser alterado (RF07) |
| `id_aprovador` | Quem aprovou a inspeção | Deve ter cargo `Aprovador`; preenchido na aprovação (RF08) |
| `observacao` | Comentário livre sobre a inspeção | Opcional |
| `versao_firmware` | Firmware do equipamento na data da inspeção | Copiada do equipamento por trigger; não pode ser alterada (RF06) |
| `versao_software` | Software do equipamento na data da inspeção | Copiada do equipamento por trigger; não pode ser alterada (RF06) |
| `data_hora` | Data e hora da inspeção | Preenchida automaticamente; não pode ser alterada |
| `id_responsavel_alteracao` | Responsável pela última correção | Obrigatório ao corrigir; cargo `Aprovador` (RF05, RF07) |
| `justificativa_alteracao` | Justificativa da última correção | Mínimo de 10 caracteres e diferente da anterior (RF05) |

## `historico_equipamento`

| Coluna | Descrição |
|---|---|
| `id_historico` | Identificador do registro de histórico |
| `id_equipamento` | Equipamento alterado |
| `firmware_anterior`, `software_anterior` | Versões antes da mudança (nulas no cadastro inicial) |
| `firmware_novo`, `software_novo` | Versões depois da mudança |
| `id_usuario` | Quem fez a mudança (com cargo registrado via `usuario`) |
| `justificativa` | Motivo da mudança (no cadastro inicial: "Cadastro inicial do equipamento") |
| `data_hora` | Data e hora da mudança |

## `historico_inspecao`

| Coluna | Descrição |
|---|---|
| `id_historico` | Identificador do registro de histórico |
| `id_inspecao` | Inspeção corrigida |
| `medicao_anterior`, `medicao_nova` | Medição antes e depois da correção |
| `aprovada_anterior`, `aprovada_nova` | Aprovação antes e depois da correção |
| `observacao_nova` | Observação após a correção |
| `id_usuario` | Quem fez a correção (cargo `Aprovador`) |
| `justificativa` | Motivo da correção |
| `data_hora` | Data e hora da correção |

## Objetos do banco

| Objeto | Tipo | Descrição |
|---|---|---|
| `v_status_atual_equipamento` | View | Status atual de cada equipamento com os dados da última inspeção, inspetor e aprovador com cargos |
| `trg_equip_bi` | Trigger | Somente `Cadastrador` cadastra equipamentos (RF07) |
| `trg_insp_bi` | Trigger | Somente `Inspetor` registra inspeções (RF07) |
| `trg_insp_bu` | Trigger | Somente `Aprovador` corrige ou aprova inspeções (RF07, RF08) |
| `trg_*` | Triggers | Regras RF04, RF05 e RF06; lista completa em `docs/modelo-relacional.md` |
