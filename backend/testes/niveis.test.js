import { describe, it } from "node:test";
import assert from "node:assert/strict";
import { classificar } from "../regras.js";
import { criarSistema } from "../dominio.js";

describe("Níveis de teste — os mesmos fluxos, objetivos diferentes", () => {
    it("Unidade (RF03): a regra de classificação isolada, sem cadastro nem inspeção", () => {
        assert.equal(classificar(9.99), "Bloqueado");
        assert.equal(classificar(10.0), "Apto");
        assert.equal(classificar(20.0), "Apto");
        assert.equal(classificar(20.01), "Bloqueado");
    });

    it("Integração (RF04): inspeção atualiza o status do equipamento", () => {
        const s = criarSistema();
        s.cadastrar({
            idUsuario: 1,
            idEquipamento: "EQP-200",
            versaoFirmware: "FW 1",
            versaoSoftware: "SW 1",
        });
        const semAprovacao = s.registrarInspecao("EQP-200", { idUsuario: 4, medicao: 12 });
        assert.equal(semAprovacao.equipamento.status, "Bloqueado");

        const { inspecao } = s.registrarInspecao("EQP-200", { idUsuario: 4, medicao: 12 });
        const comAprovacao = s.corrigirInspecao(inspecao.id, {
            idUsuario: 6,
            aprovada: true,
            justificativa: "Inspeção conferida e aprovada",
        });
        assert.equal(comAprovacao.equipamento.status, "Apto");

        const revogada = s.corrigirInspecao(inspecao.id, {
            idUsuario: 6,
            aprovada: false,
            justificativa: "Aprovação revogada após nova checagem",
        });
        assert.equal(revogada.equipamento.status, "Bloqueado");
    });

    it("Sistema: cadastrar → inspecionar → aprovar → tentar excluir (RF01, RF04, RF06)", () => {
        const s = criarSistema();
        const eq = s.cadastrar({
            idUsuario: 1,
            idEquipamento: "EQP-300",
            versaoFirmware: "FW 2.0.0",
            versaoSoftware: "SW 2.0.0",
        });
        assert.equal(eq.status, "Bloqueado");
        assert.equal(eq.cadastradoPor, "Maria Silva");

        const inspecao = s.registrarInspecao("EQP-300", { idUsuario: 4, medicao: 11.5 });
        assert.equal(inspecao.equipamento.status, "Bloqueado");
        assert.equal(inspecao.inspecao.versaoFirmware, "FW 2.0.0");

        const aprovada = s.corrigirInspecao(inspecao.inspecao.id, {
            idUsuario: 6,
            aprovada: true,
            justificativa: "Medição conferida na bancada",
        });
        assert.equal(aprovada.equipamento.status, "Apto");

        assert.throws(() => s.excluirEquipamento("EQP-300"));
        assert.equal(s.equipamentos.length, 1);
        assert.ok(s.historicoVersoes.length >= 1);
        assert.ok(s.linhaDoTempo("EQP-300").length >= 2);
    });

    it("Aceitação (RF04): equipamento bloqueado volta a Apto após inspeção aprovada dentro da faixa", () => {
        const s = criarSistema();
        s.cadastrar({
            idUsuario: 1,
            idEquipamento: "EQP-400",
            versaoFirmware: "FW 1",
            versaoSoftware: "SW 1",
        });
        s.registrarInspecao("EQP-400", { idUsuario: 4, medicao: 21 });
        assert.equal(s.buscarEquipamento("EQP-400").status, "Bloqueado");

        const { inspecao } = s.registrarInspecao("EQP-400", { idUsuario: 4, medicao: 10 });
        const { equipamento } = s.corrigirInspecao(inspecao.id, {
            idUsuario: 6,
            aprovada: true,
            justificativa: "Borda inferior validada pela qualidade",
        });
        assert.equal(equipamento.status, "Apto");
        assert.equal(equipamento.ultimaClassificacao, "Apto");
    });
});
