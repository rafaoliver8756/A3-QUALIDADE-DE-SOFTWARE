import {
    ErroNegocio,
    classificar,
    lerMedicao,
    validarIdEquipamento,
    validarVersoes,
    conferirAutor,
    atualizarStatus,
    recusarExclusao,
    recusarAlteracaoHistorico,
    exigirCargo,
    hashSenha,
    CARGOS,
} from "./regras.js";

export { ErroNegocio, classificar, lerMedicao, conferirAutor, CARGOS };

const agora = () => new Date().toISOString();

const CARGOS_PADRAO = [
    { id: 1, nome: "Cadastrador", senha: "cadastrador123" },
    { id: 2, nome: "Inspetor", senha: "inspetor123" },
    { id: 3, nome: "Aprovador", senha: "aprovador123" },
];

const USUARIOS_PADRAO = [
    { id: 1, nome: "Maria Silva", email: "maria@megacore.com", senha: "maria123", cargo: "Cadastrador" },
    { id: 2, nome: "João Souza", email: "joao@megacore.com", senha: "joao123", cargo: "Cadastrador" },
    { id: 3, nome: "Ana Lima", email: "ana@megacore.com", senha: "ana123", cargo: "Cadastrador" },
    { id: 4, nome: "Carlos Mendes", email: "carlos@megacore.com", senha: "carlos123", cargo: "Inspetor" },
    { id: 5, nome: "Fernanda Rocha", email: "fernanda@megacore.com", senha: "fernanda123", cargo: "Inspetor" },
    { id: 6, nome: "Rita Costa", email: "rita@megacore.com", senha: "rita123", cargo: "Aprovador" },
];

export function criarSistema({ popularExemplo: popular = false } = {}) {
    const usuarios = USUARIOS_PADRAO.map((u) => ({
        id: u.id,
        nome: u.nome,
        email: u.email,
        senha: hashSenha(u.senha),
        cargo: u.cargo,
        ativo: true,
    }));
    const equipamentos = [];
    const inspecoes = [];
    const historicoVersoes = [];
    const correcoes = [];
    let ordem = 0;

    function autenticar(email, senha) {
        const usuario = usuarios.find(
            (u) => u.email.toLowerCase() === String(email ?? "").trim().toLowerCase() && u.ativo,
        );
        if (!usuario || usuario.senha !== hashSenha(senha)) {
            throw new ErroNegocio(401, "E-mail ou senha inválidos.");
        }
        return { id: usuario.id, nome: usuario.nome, cargo: usuario.cargo, email: usuario.email };
    }

    function buscarUsuario(id) {
        const usuario = usuarios.find((u) => u.id === Number(id) && u.ativo);
        if (!usuario) throw new ErroNegocio(404, `Usuário ${id} não encontrado.`);
        return usuario;
    }

    function buscarEquipamento(id) {
        const eq = equipamentos.find((e) => e.idEquipamento === id);
        if (!eq) throw new ErroNegocio(404, `Equipamento ${id} não encontrado.`);
        return eq;
    }

    function buscarInspecao(id) {
        const insp = inspecoes.find((i) => i.id === Number(id));
        if (!insp) throw new ErroNegocio(404, `Inspeção ${id} não encontrada.`);
        return insp;
    }

    function resumo(eq) {
        const ultima = inspecoes.filter((i) => i.idEquipamento === eq.idEquipamento).at(-1);
        return {
            ...eq,
            ultimaMedicao: ultima?.medicao ?? null,
            ultimaClassificacao: ultima?.classificacao ?? null,
            ultimaInspecao: ultima?.dataHora ?? null,
        };
    }

    function cadastrar(corpo) {
        const usuario = buscarUsuario(corpo.idUsuario);
        exigirCargo(usuario, "Cadastrador", "cadastrar equipamentos");

        const { idEquipamento, versaoFirmware, versaoSoftware } = corpo;

        validarIdEquipamento(idEquipamento);
        const { firmware, software } = validarVersoes(versaoFirmware, versaoSoftware);
        if (equipamentos.some((e) => e.idEquipamento === idEquipamento)) {
            throw new ErroNegocio(409, `Já existe um equipamento com o ID ${idEquipamento}.`);
        }

        const eq = {
            idEquipamento,
            versaoFirmware: firmware,
            versaoSoftware: software,
            status: "Bloqueado",
            idCadastrador: usuario.id,
            cadastradoPor: usuario.nome,
            cadastradoEm: agora(),
        };
        equipamentos.push(eq);
        historicoVersoes.push({
            id: historicoVersoes.length + 1,
            idEquipamento,
            firmwareAnterior: null,
            softwareAnterior: null,
            firmwareNovo: eq.versaoFirmware,
            softwareNovo: eq.versaoSoftware,
            idUsuario: usuario.id,
            responsavel: usuario.nome,
            cargo: usuario.cargo,
            justificativa: "Cadastro inicial do equipamento",
            dataHora: eq.cadastradoEm,
            ordem: ++ordem,
        });
        return resumo(eq);
    }

    function registrarInspecao(idEquipamento, corpo) {
        const eq = buscarEquipamento(idEquipamento);
        const usuario = buscarUsuario(corpo.idUsuario);
        exigirCargo(usuario, "Inspetor", "registrar inspeções");
        const medicao = lerMedicao(corpo.medicao);

        const inspecao = {
            id: inspecoes.length + 1,
            idEquipamento,
            medicao,
            classificacao: classificar(medicao),
            aprovada: false,
            idInspetor: usuario.id,
            responsavel: usuario.nome,
            cargo: usuario.cargo,
            observacao: corpo.observacao || null,
            versaoFirmware: eq.versaoFirmware,
            versaoSoftware: eq.versaoSoftware,
            dataHora: agora(),
            ordem: ++ordem,
        };
        inspecoes.push(inspecao);
        atualizarStatus(eq, inspecao);
        return { inspecao, equipamento: resumo(eq) };
    }

    function corrigirInspecao(id, corpo) {
        const insp = buscarInspecao(id);
        const eq = buscarEquipamento(insp.idEquipamento);
        const usuario = buscarUsuario(corpo.idUsuario);
        exigirCargo(usuario, "Aprovador", "corrigir ou aprovar inspeções");

        const medicao = corpo.medicao === undefined ? insp.medicao : lerMedicao(corpo.medicao);
        const aprovada = corpo.aprovada === undefined ? insp.aprovada : corpo.aprovada === true;
        const observacao = corpo.observacao === undefined ? insp.observacao : corpo.observacao;
        if (medicao === insp.medicao && aprovada === insp.aprovada && observacao === insp.observacao) {
            throw new ErroNegocio(400, "Nenhuma alteração informada.");
        }

        const anterior = correcoes.filter((c) => c.idInspecao === insp.id).at(-1)?.justificativa;
        const autor = conferirAutor(
            { responsavel: usuario.nome, justificativa: corpo.justificativa },
            anterior,
        );

        correcoes.push({
            id: correcoes.length + 1,
            idInspecao: insp.id,
            idEquipamento: insp.idEquipamento,
            medicaoAnterior: insp.medicao,
            medicaoNova: medicao,
            aprovadaAnterior: insp.aprovada,
            aprovadaNova: aprovada,
            idUsuario: usuario.id,
            ...autor,
            cargo: usuario.cargo,
            dataHora: agora(),
            ordem: ++ordem,
        });
        Object.assign(insp, {
            medicao,
            aprovada,
            observacao,
            classificacao: classificar(medicao),
            idAprovador: aprovada ? usuario.id : insp.idAprovador ?? null,
            aprovador: aprovada ? usuario.nome : insp.aprovador ?? null,
        });
        const ultima = inspecoes.filter((i) => i.idEquipamento === eq.idEquipamento).at(-1);
        if (ultima === insp) atualizarStatus(eq, insp);
        return { inspecao: insp, equipamento: resumo(eq) };
    }

    function alterarVersoes(id, corpo) {
        const eq = buscarEquipamento(id);
        const usuario = buscarUsuario(corpo.idUsuario);
        exigirCargo(usuario, "Cadastrador", "alterar versões");

        const firmware = corpo.versaoFirmware?.trim() || eq.versaoFirmware;
        const software = corpo.versaoSoftware?.trim() || eq.versaoSoftware;
        if (firmware === eq.versaoFirmware && software === eq.versaoSoftware) {
            throw new ErroNegocio(400, "Nenhuma alteração de versão informada.");
        }

        const anterior = historicoVersoes.filter((h) => h.idEquipamento === id).at(-1)?.justificativa;
        const autor = conferirAutor(
            { responsavel: usuario.nome, justificativa: corpo.justificativa },
            anterior,
        );

        historicoVersoes.push({
            id: historicoVersoes.length + 1,
            idEquipamento: id,
            firmwareAnterior: eq.versaoFirmware,
            softwareAnterior: eq.versaoSoftware,
            firmwareNovo: firmware,
            softwareNovo: software,
            idUsuario: usuario.id,
            ...autor,
            cargo: usuario.cargo,
            dataHora: agora(),
            ordem: ++ordem,
        });
        eq.versaoFirmware = firmware;
        eq.versaoSoftware = software;
        return resumo(eq);
    }

    function linhaDoTempo(id) {
        buscarEquipamento(id);
        const eventos = [];

        for (const h of historicoVersoes.filter((h) => h.idEquipamento === id)) {
            eventos.push({
                ordem: h.ordem,
                dataHora: h.dataHora,
                evento: h.firmwareAnterior === null ? "Cadastro" : "Mudança de versão",
                detalhe: `firmware ${h.firmwareAnterior ?? "-"} -> ${h.firmwareNovo}, software ${h.softwareAnterior ?? "-"} -> ${h.softwareNovo}, por ${h.responsavel} (${h.cargo}): ${h.justificativa}`,
            });
        }
        for (const i of inspecoes.filter((i) => i.idEquipamento === id)) {
            eventos.push({
                ordem: i.ordem,
                dataHora: i.dataHora,
                evento: "Inspeção",
                detalhe: `#${i.id}: medição ${i.medicao.toFixed(2)} (${i.classificacao}), aprovada=${i.aprovada ? "sim" : "não"}, por ${i.responsavel} (${i.cargo})`,
            });
        }
        for (const c of correcoes.filter((c) => c.idEquipamento === id)) {
            eventos.push({
                ordem: c.ordem,
                dataHora: c.dataHora,
                evento: "Correção de inspeção",
                detalhe: `#${c.idInspecao}: medição ${c.medicaoAnterior.toFixed(2)} -> ${c.medicaoNova.toFixed(2)}, aprovada ${c.aprovadaAnterior ? "sim" : "não"} -> ${c.aprovadaNova ? "sim" : "não"}, por ${c.responsavel} (${c.cargo}): ${c.justificativa}`,
            });
        }
        return eventos.sort((a, b) => a.ordem - b.ordem);
    }

    function excluirEquipamento() {
        recusarExclusao("equipamentos");
    }

    function alterarHistorico(id, campos) {
        const registro = historicoVersoes.find((h) => h.id === Number(id));
        if (!registro) throw new ErroNegocio(404, "Registro de histórico não encontrado.");
        if (campos && Object.keys(campos).length) recusarAlteracaoHistorico();
        return registro;
    }

    if (popular) {
        cadastrar({ idUsuario: 1, idEquipamento: "EQP-001", versaoFirmware: "FW 2.1.0", versaoSoftware: "SW 5.3.2" });
        registrarInspecao("EQP-001", { idUsuario: 4, medicao: 15.5 });
        corrigirInspecao(1, { idUsuario: 6, aprovada: true, justificativa: "Medição conferida e aprovada pela qualidade" });
        cadastrar({ idUsuario: 1, idEquipamento: "EQP-002", versaoFirmware: "FW 2.1.0", versaoSoftware: "SW 5.3.2" });
        registrarInspecao("EQP-002", { idUsuario: 4, medicao: 18 });
        corrigirInspecao(2, { idUsuario: 6, aprovada: true, justificativa: "Aprovação após revisão da evidência de calibração" });
        cadastrar({ idUsuario: 2, idEquipamento: "EQP-003", versaoFirmware: "FW 1.9.5", versaoSoftware: "SW 5.4.0" });
        registrarInspecao("EQP-003", { idUsuario: 5, medicao: 22.3 });
        registrarInspecao("EQP-003", { idUsuario: 5, medicao: 14 });
        cadastrar({ idUsuario: 2, idEquipamento: "EQP-004", versaoFirmware: "FW 3.0.1", versaoSoftware: "SW 6.1.0" });
        registrarInspecao("EQP-004", { idUsuario: 5, medicao: 25 });
        cadastrar({ idUsuario: 3, idEquipamento: "EQP-005", versaoFirmware: "FW 3.0.1", versaoSoftware: "SW 6.0.0" });
        alterarVersoes("EQP-001", {
            idUsuario: 3,
            versaoFirmware: "FW 2.2.0",
            justificativa: "Atualização para corrigir falha de comunicação",
        });
    }

    return {
        usuarios,
        equipamentos,
        inspecoes,
        historicoVersoes,
        correcoes,
        autenticar,
        cadastrar,
        registrarInspecao,
        corrigirInspecao,
        alterarVersoes,
        buscarEquipamento,
        buscarUsuario,
        resumo,
        linhaDoTempo,
        excluirEquipamento,
        alterarHistorico,
    };
}
