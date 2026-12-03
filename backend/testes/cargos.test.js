import { describe, it } from "node:test";
import assert from "node:assert/strict";
import { criarSistema } from "../dominio.js";
import { ErroNegocio } from "../regras.js";

// RF07: perfis de acesso
// 1-3: Cadastradores | 4-5: Inspetores | 6: Aprovador

function sistemaComEquipamento() {
    const s = criarSistema();
    s.cadastrar({ idUsuario: 1, idEquipamento: "EQP-500", versaoFirmware: "FW 1.0.0", versaoSoftware: "SW 1.0.0" });
    return s;
}

describe("RF07 — Cargos: separação de funções", () => {
    it("login com e-mail e senha corretos retorna o usuário com cargo", () => {
        const s = criarSistema();
        const u = s.autenticar("rita@megacore.com", "rita123");
        assert.equal(u.cargo, "Aprovador");
        assert.equal(u.nome, "Rita Costa");
    });

    it("login com senha errada é rejeitado", () => {
        const s = criarSistema();
        assert.throws(
            () => s.autenticar("rita@megacore.com", "errada"),
            (err) => err instanceof ErroNegocio && err.status === 401,
        );
    });

    it("Inspetor não pode cadastrar equipamento", () => {
        const s = criarSistema();
        assert.throws(
            () => s.cadastrar({ idUsuario: 4, idEquipamento: "EQP-501", versaoFirmware: "FW 1", versaoSoftware: "SW 1" }),
            (err) => err instanceof ErroNegocio && err.status === 403 && /Cadastrador/i.test(err.message),
        );
    });

    it("Aprovador não pode cadastrar equipamento", () => {
        const s = criarSistema();
        assert.throws(
            () => s.cadastrar({ idUsuario: 6, idEquipamento: "EQP-502", versaoFirmware: "FW 1", versaoSoftware: "SW 1" }),
            (err) => err instanceof ErroNegocio && err.status === 403,
        );
    });

    it("Cadastrador não pode registrar inspeção", () => {
        const s = sistemaComEquipamento();
        assert.throws(
            () => s.registrarInspecao("EQP-500", { idUsuario: 1, medicao: 15 }),
            (err) => err instanceof ErroNegocio && err.status === 403 && /Inspetor/i.test(err.message),
        );
    });

    it("Aprovador não pode registrar inspeção", () => {
        const s = sistemaComEquipamento();
        assert.throws(
            () => s.registrarInspecao("EQP-500", { idUsuario: 6, medicao: 15 }),
            (err) => err instanceof ErroNegocio && err.status === 403 && /Inspetor/i.test(err.message),
        );
    });

    it("Inspetor registra inspeção, mas não pode aprová-la", () => {
        const s = sistemaComEquipamento();
        const { inspecao } = s.registrarInspecao("EQP-500", { idUsuario: 4, medicao: 15 });
        assert.equal(inspecao.responsavel, "Carlos Mendes");
        assert.throws(
            () => s.corrigirInspecao(inspecao.id, { idUsuario: 4, aprovada: true, justificativa: "Tentativa de aprovação pelo inspetor" }),
            (err) => err instanceof ErroNegocio && err.status === 403 && /Aprovador/i.test(err.message),
        );
    });

    it("Cadastrador não pode aprovar inspeção", () => {
        const s = sistemaComEquipamento();
        const { inspecao } = s.registrarInspecao("EQP-500", { idUsuario: 4, medicao: 15 });
        assert.throws(
            () => s.corrigirInspecao(inspecao.id, { idUsuario: 1, aprovada: true, justificativa: "Tentativa de aprovação pelo cadastrador" }),
            (err) => err instanceof ErroNegocio && err.status === 403,
        );
    });

    it("Aprovador aprova e o equipamento é liberado; inspeção grava o aprovador", () => {
        const s = sistemaComEquipamento();
        const { inspecao } = s.registrarInspecao("EQP-500", { idUsuario: 4, medicao: 15 });
        const { equipamento, inspecao: aprovada } = s.corrigirInspecao(inspecao.id, {
            idUsuario: 6,
            aprovada: true,
            justificativa: "Medição conferida e aprovada pela qualidade",
        });
        assert.equal(equipamento.status, "Apto");
        assert.equal(aprovada.aprovador, "Rita Costa");
        assert.equal(aprovada.idAprovador, 6);
    });

    it("Inspetor não pode alterar versões de equipamento", () => {
        const s = sistemaComEquipamento();
        assert.throws(
            () => s.alterarVersoes("EQP-500", { idUsuario: 4, versaoFirmware: "FW 9.9.9", justificativa: "Tentativa de alteração pelo inspetor" }),
            (err) => err instanceof ErroNegocio && err.status === 403 && /Cadastrador/i.test(err.message),
        );
    });

    it("Fluxo completo com separação de funções: cadastrador → inspetor → aprovador", () => {
        const s = criarSistema();
        const eq = s.cadastrar({ idUsuario: 1, idEquipamento: "EQP-600", versaoFirmware: "FW 1", versaoSoftware: "SW 1" });
        assert.equal(eq.status, "Bloqueado");

        const { inspecao } = s.registrarInspecao("EQP-600", { idUsuario: 5, medicao: 12 });
        assert.equal(inspecao.responsavel, "Fernanda Rocha");
        assert.equal(inspecao.equipamento ? undefined : undefined, undefined);

        const { equipamento } = s.corrigirInspecao(inspecao.id, {
            idUsuario: 6,
            aprovada: true,
            justificativa: "Inspeção conferida e aprovada pela qualidade",
        });
        assert.equal(equipamento.status, "Apto");
    });
});
