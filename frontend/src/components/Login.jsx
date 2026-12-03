import { useState } from "react";
import { entrar } from "../services/api";

const CONTAS = [
    { email: "maria@megacore.com", senha: "maria123", cargo: "Cadastrador" },
    { email: "carlos@megacore.com", senha: "carlos123", cargo: "Inspetor" },
    { email: "rita@megacore.com", senha: "rita123", cargo: "Aprovador" },
];

export default function Login({ aoEntrar }) {
    const [email, setEmail] = useState("");
    const [senha, setSenha] = useState("");
    const [erro, setErro] = useState(null);

    async function handleSubmit(e) {
        e.preventDefault();
        setErro(null);
        try {
            const usuario = await entrar(email.trim(), senha);
            aoEntrar(usuario);
        } catch (err) {
            setErro(err.message);
        }
    }

    return (
        <div className="login">
            <form className="card login-card" onSubmit={handleSubmit}>
                <h1>EquipCheck Mini</h1>
                <p className="nota">MegaCore Labs · inspeção e liberação de equipamentos</p>
                <label>
                    E-mail
                    <input
                        type="email"
                        value={email}
                        onChange={(e) => setEmail(e.target.value)}
                        placeholder="seu.nome@megacore.com"
                        required
                        autoFocus
                    />
                </label>
                <label>
                    Senha
                    <input
                        type="password"
                        value={senha}
                        onChange={(e) => setSenha(e.target.value)}
                        placeholder="••••••••"
                        required
                    />
                </label>
                {erro && <p className="erro">{erro}</p>}
                <button type="submit">Entrar</button>
                <div className="contas">
                    <p className="nota">Contas de demonstração:</p>
                    {CONTAS.map((c) => (
                        <button
                            key={c.email}
                            type="button"
                            className="conta"
                            onClick={() => { setEmail(c.email); setSenha(c.senha); }}
                        >
                            <strong>{c.cargo}</strong> {c.email} / {c.senha}
                        </button>
                    ))}
                </div>
            </form>
        </div>
    );
}
