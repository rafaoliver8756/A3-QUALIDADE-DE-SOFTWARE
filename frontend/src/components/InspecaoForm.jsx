import { useState } from "react";
import { registrarInspecao } from "../services/api";
import Campo from "./Campo";

export default function InspecaoForm({ idEquipamento, usuario, aoSalvar }) {
    const [form, setForm] = useState({ medicao: "", observacao: "" });
    const [erro, setErro] = useState(null);
    const podeInspecionar = usuario.cargo === "Inspetor";

    function handleChange(e) {
        setForm({ ...form, [e.target.name]: e.target.value });
    }

    async function handleSubmit(e) {
        e.preventDefault();
        setErro(null);

        try {
            const { inspecao, equipamento } = await registrarInspecao(idEquipamento, {
                ...form,
                idUsuario: usuario.id,
                observacao: form.observacao.trim() || null,
            });
            setForm({ ...form, medicao: "", observacao: "" });
            const statusMsg = equipamento.status === "Apto"
                ? `Inspeção #${inspecao.id} registrada. Medição ${inspecao.classificacao === "Apto" ? "dentro" : "fora"} da faixa. Equipamento liberado como Apto.`
                : `Inspeção #${inspecao.id} registrada. Medição ${inspecao.classificacao === "Apto" ? "dentro da faixa, mas aguarda aprovação" : "fora da faixa"}. Equipamento Bloqueado.`;
            aoSalvar(statusMsg, equipamento.status);
        } catch (err) {
            setErro(err.message);
        }
    }

    if (!podeInspecionar) {
        return <p className="nota">Somente Inspetor registra inspeções. Você está logado como {usuario.cargo}.</p>;
    }

    return (
        <form className="card linha" onSubmit={handleSubmit}>
            <h3>Registrar inspeção</h3>
            <Campo label="Medição (10 a 20 é apto)" name="medicao" placeholder="15.50"
                value={form.medicao} onChange={handleChange} required />
            <Campo label="Observação" name="observacao" value={form.observacao} onChange={handleChange} />
            <p className="nota">Responsável: {usuario.nome} (Inspetor).</p>
            {erro && <p className="erro">{erro}</p>}
            <button type="submit">Registrar</button>
        </form>
    );
}
