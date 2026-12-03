# Diagrama Entidade-Relacionamento (DER) Conceitual — EquipCheck Mini

## Entidades e atributos

| Entidade | Identificador | Atributos |
|---|---|---|
| Cargo | `id_cargo` | nome (Cadastrador, Inspetor, Aprovador) |
| Usuário | `id_usuario` | nome, e-mail, senha, ativo, cadastrado em |
| Equipamento | `id_equipamento` | versão de firmware, versão de software, status, cadastrado em |
| Inspeção | `id_inspecao` | medição, classificação (derivado), aprovada, observação, data e hora, versão de firmware vigente, versão de software vigente |
| Alteração de versão | `id_historico` | firmware anterior, software anterior, firmware novo, software novo, justificativa, data e hora |
| Correção de inspeção | `id_historico` | medição anterior, medição nova, aprovada anterior, aprovada nova, observação nova, justificativa, data e hora |

## Relacionamentos

| Relacionamento | Entidades | Cardinalidade | Participação |
|---|---|---|---|
| pertence a | Usuário — Cargo | N:1 | Usuário total; Cargo parcial |
| cadastra | Usuário (Cadastrador) — Equipamento | 1:N | Equipamento total |
| altera versão de | Usuário (Cadastrador) — Equipamento (via Alteração de versão) | 1:N | — |
| inspeciona | Usuário (Inspetor) — Inspeção | 1:N | Inspeção total |
| aprova | Usuário (Aprovador) — Inspeção | 1:N | Inspeção parcial (nula até a aprovação) |
| corrige | Usuário (Aprovador) — Correção de inspeção | 1:N | Correção total |
| é inspecionado | Equipamento — Inspeção | 1:N | Inspeção total; Equipamento parcial |
| sofre alteração | Equipamento — Alteração de versão | 1:N | Alteração total; Equipamento parcial |
| sofre correção | Inspeção — Correção de inspeção | 1:N | Correção total; Inspeção parcial |

## Observações de modelagem

- **Atributo derivado:** `classificação` é calculada a partir da medição (Apto entre 10.00 e 20.00, inclusive).
- **Atributos multivalorados:** não há.
- **Relacionamentos N:N e entidades associativas:** não há; todos os relacionamentos são 1:N.
- **Entidades de histórico:** *Alteração de versão* e *Correção de inspeção* existem para atender RF05 e RF06 e só admitem inserção.
- **Versões vigentes na inspeção:** são atributos da inspeção porque registram as versões da época, e o equipamento muda de versão ao longo do tempo.
- **Separação de funções:** quem cadastra (Cadastrador) não inspeciona; quem inspeciona (Inspetor) não aprova; quem aprova (Aprovador) é o único que pode liberar o equipamento. Os responsáveis deixam de ser texto livre e passam a ser usuários com cargo.

## Diagrama

O arquivo `docs/der.png` contém o diagrama visual gerado em ferramenta de modelagem.
