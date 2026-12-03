// Regras de negócio do EquipCheck Mini (RF01 a RF08).
// Funções puras, testadas em isolamento (unidade) e reutilizadas pelo domínio.

import { createHash } from "node:crypto";

export class ErroNegocio extends Error {
    constructor(status, mensagem) {
        super(mensagem);
        this.status = status;
    }
}

// RF03 — faixa didática 10.00 a 20.00, inclusive
export function classificar(medicao) {
    return medicao >= 10 && medicao <= 20 ? "Apto" : "Bloqueado";
}

// RF02 — medição numérica (aceita vírgula)
export function lerMedicao(valor) {
    const bruto = String(valor ?? "").trim();
    const numero = Number(bruto.replace(",", "."));
    if (bruto === "" || Number.isNaN(numero)) throw new ErroNegocio(400, "Medição inválida.");
    return Math.round(numero * 100) / 100;
}

// RF01 — identificador no formato EQP-001
export function validarIdEquipamento(id) {
    if (!/^EQP-\d{3}$/.test(id ?? "")) throw new ErroNegocio(400, "O ID deve seguir o formato EQP-001.");
}

// RF01 — versões de firmware e software obrigatórias
export function validarVersoes(firmware, software) {
    const fw = firmware?.trim();
    const sw = software?.trim();
    if (!fw || !sw) throw new ErroNegocio(400, "As versões são obrigatórias.");
    return { firmware: fw, software: sw };
}

// RF05 — responsável e justificativa (mín. 10 caracteres e diferente da anterior)
export function conferirAutor({ responsavel, justificativa }, anterior) {
    if (!responsavel?.trim()) throw new ErroNegocio(400, "O responsável é obrigatório.");
    const texto = (justificativa ?? "").trim();
    if (texto.length < 10) throw new ErroNegocio(400, "A justificativa precisa ter pelo menos 10 caracteres.");
    if (texto === anterior) throw new ErroNegocio(400, "A justificativa não pode ser igual à anterior.");
    return { responsavel: responsavel.trim(), justificativa: texto };
}

// RF04 — fora da faixa ou sem aprovação: Bloqueado; dentro da faixa e aprovada: Apto
export function atualizarStatus(eq, ultima) {
    if (!ultima || ultima.classificacao === "Bloqueado" || !ultima.aprovada) eq.status = "Bloqueado";
    else eq.status = "Apto";
}

export function recusarExclusao(entidade) {
    throw new ErroNegocio(403, `Exclusão de ${entidade} é bloqueada.`);
}

export function recusarAlteracaoHistorico() {
    throw new ErroNegocio(403, "Registros de histórico não podem ser alterados nem excluídos.");
}

// RF07 — perfis de acesso: Cadastrador, Inspetor e Aprovador
export const CARGOS = {
    Cadastrador: "Cadastrador",
    Inspetor: "Inspetor",
    Aprovador: "Aprovador",
};

export function hashSenha(senha) {
    return createHash("sha256").update(String(senha ?? "")).digest("hex");
}

export function exigirCargo(usuario, cargo, acao) {
    if (!usuario) throw new ErroNegocio(401, "Usuário não autenticado.");
    if (usuario.cargo !== cargo) {
        throw new ErroNegocio(403, `Somente ${cargo} pode ${acao}.`);
    }
    return usuario;
}
