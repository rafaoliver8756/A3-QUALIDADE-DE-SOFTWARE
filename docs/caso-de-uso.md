# Diagrama de Caso de Uso — EquipCheck Mini

## Atores

| Ator | Descrição |
|---|---|
| Cadastrador (Engenharia / Integração) | Cadastra equipamentos e altera versões de firmware e software |
| Inspetor / Técnico | Executa inspeções e registra as medições |
| Aprovador (Qualidade) | Aprova inspeções e justifica correções |

Todos os atores são `usuario` autenticados (e-mail e senha, RF07); o cargo define o que cada um pode fazer.

## Casos de uso

| ID | Caso de uso | Atores | Requisito |
|---|---|---|---|
| UC00 | Autenticar no sistema (login por e-mail e senha) | Todos | RF07 |
| UC01 | Cadastrar equipamento | Cadastrador | RF01, RF07 |
| UC02 | Consultar status dos equipamentos | Todos | RF03, RF04 |
| UC03 | Registrar inspeção | Inspetor | RF02, RF03, RF07 |
| UC04 | Classificar medição (Apto / Bloqueado) | Incluído por UC03 | RF03 |
| UC05 | Aprovar inspeção | Aprovador | RF04, RF05, RF07, RF08 |
| UC06 | Corrigir dados de inspeção | Aprovador | RF05, RF06, RF07 |
| UC07 | Alterar versões de firmware e software | Cadastrador | RF05, RF06, RF07 |
| UC08 | Atualizar status do equipamento | Incluído por UC03, UC05 e UC06 | RF04 |
| UC09 | Registrar responsável e justificativa | Incluído por UC05, UC06 e UC07 | RF05 |
| UC10 | Consultar histórico de inspeções e mudanças | Todos | RF06 |
| UC11 | Registrar histórico da mudança | Incluído por UC01, UC05, UC06 e UC07 | RF06 |

## Relações

- Todas as relações entre casos de uso do diagrama são `«include»`: a execução do caso de uso base sempre dispara o incluído.
- Não há relações `«extend»`, porque nenhum comportamento é opcional.

## Descrição textual dos casos de uso principais

### UC03 — Registrar inspeção

- **Ator principal:** Inspetor (cargo verificado pelo trigger `trg_insp_bi`).
- **Pré-condição:** o usuário está autenticado e o equipamento está cadastrado.
- **Fluxo principal:** o ator informa o equipamento e a medição; o sistema grava a inspeção com o `id_inspetor` do usuário logado, copia as versões vigentes, classifica a medição (UC04) e atualiza o status do equipamento (UC08).
- **Fluxo alternativo:** se a medição estiver fora da faixa de 10 a 20, a classificação é Bloqueado e o equipamento passa a Bloqueado.
- **Fluxo de exceção:** usuário sem cargo Inspetor, equipamento inexistente ou medição inválida: o registro é rejeitado.
- **Pós-condição:** inspeção gravada (sem aprovação) e status do equipamento atualizado.

### UC05 — Aprovar inspeção

- **Ator principal:** Aprovador (cargo verificado pelo trigger `trg_insp_bu` e por `exigirCargo`).
- **Pré-condição:** o usuário está autenticado com cargo Aprovador e existe uma inspeção ainda não aprovada.
- **Fluxo principal:** o ator marca a inspeção como aprovada informando uma justificativa (UC09); o sistema grava o `id_aprovador`, registra a correção no histórico (UC11) e reavalia o status (UC08).
- **Fluxo alternativo:** se a inspeção aprovada estiver dentro da faixa e for a mais recente do equipamento, o equipamento volta a Apto.
- **Fluxo de exceção:** usuário sem cargo Aprovador, justificativa curta ou repetida: a aprovação é rejeitada.
- **Pós-condição:** aprovação e aprovador registrados; equipamento Apto apenas se RF04 for atendido.

### UC07 — Alterar versões de firmware e software

- **Ator principal:** Cadastrador (cargo verificado pelo trigger `trg_equip_bu` e por `exigirCargo`).
- **Pré-condição:** o usuário está autenticado com cargo Cadastrador e o equipamento está cadastrado.
- **Fluxo principal:** o ator informa as novas versões e uma justificativa (UC09); o sistema atualiza o equipamento e grava no histórico os valores anteriores e novos (UC11).
- **Fluxo de exceção:** usuário sem cargo Cadastrador, versão vazia ou justificativa inválida: a alteração é rejeitada.
- **Pós-condição:** novas inspeções passam a registrar as novas versões; inspeções antigas mantêm as versões da época.
