import { useEffect, useState } from "react";
import EquipamentoDetalhe from "./components/EquipamentoDetalhe";
import EquipamentoForm from "./components/EquipamentoForm";
import EquipamentoLista from "./components/EquipamentoLista";
import Login from "./components/Login";
import { listarEquipamentos, usuarioSalvo, sair } from "./services/api";
import "./App.css";

export default function App() {
    const [usuario, setUsuario] = useState(() => usuarioSalvo());
    const [equipamentos, setEquipamentos] = useState([]);
    const [selecionado, setSelecionado] = useState(null);
    const [cadastrando, setCadastrando] = useState(false);
    const [erro, setErro] = useState(null);

    const ehCadastrador = usuario?.cargo === "Cadastrador";

    function carregar() {
        listarEquipamentos()
            .then((lista) => setEquipamentos(lista))
            .catch((err) => setErro(err.message));
    }

    useEffect(() => {
        if (usuario) carregar();
    }, [usuario]);

    function aoCadastrar(id) {
        setCadastrando(false);
        setSelecionado(id);
        carregar();
    }

    if (!usuario) {
        return (
            <Login aoEntrar={(u) => setUsuario(u)} />
        );
    }

    const aptos = equipamentos.filter((eq) => eq.status === "Apto").length;

    return (
        <div className="app">
            <header>
                <div>
                    <h1>EquipCheck Mini</h1>
                    <p>MegaCore Labs · inspeção e liberação de equipamentos</p>
                </div>
                <div className="resumo">
                    <div><strong>{equipamentos.length}</strong><span>equipamentos</span></div>
                    <div><strong>{aptos}</strong><span>aptos</span></div>
                    <div><strong>{equipamentos.length - aptos}</strong><span>bloqueados</span></div>
                    <div className="usuario">
                        <strong>{usuario.nome}</strong>
                        <span>{usuario.cargo}</span>
                        <button className="secundario" onClick={() => { sair(); setUsuario(null); }}>Sair</button>
                    </div>
                </div>
            </header>

            {erro && <p className="erro">{erro}</p>}

            <main>
                <aside>
                    {ehCadastrador
                        ? <button onClick={() => setCadastrando(true)}>+ Novo equipamento</button>
                        : <p className="nota">Somente Cadastrador cadastra equipamentos.</p>}
                    <EquipamentoLista equipamentos={equipamentos} selecionado={selecionado} aoSelecionar={(id) => { setSelecionado(id); setCadastrando(false); }} />
                </aside>

                <div>
                    {cadastrando && ehCadastrador && <EquipamentoForm usuario={usuario} aoCadastrar={aoCadastrar} aoCancelar={() => setCadastrando(false)} />}
                    {!cadastrando && selecionado && <EquipamentoDetalhe key={selecionado} id={selecionado} usuario={usuario} aoMudar={carregar} />}
                    {!cadastrando && !selecionado && <p className="vazio">Selecione um equipamento na lista{ehCadastrador ? " ou clique em + Novo equipamento para cadastrar" : ""}.</p>}
                </div>
            </main>
        </div>
    );
}
