USE equipcheck;

-- Cargos e senha padrão de cada perfil
INSERT INTO cargo (nome, senha) VALUES
  ('Cadastrador', SHA2('cadastrador123', 256)),
  ('Inspetor',    SHA2('inspetor123', 256)),
  ('Aprovador',   SHA2('aprovador123', 256));

-- Usuários de cada cargo
INSERT INTO usuario (nome, email, senha, id_cargo) VALUES
  ('Maria Silva',     'maria@megacore.com',   SHA2('maria123', 256), 1),
  ('João Souza',      'joao@megacore.com',    SHA2('joao123', 256),  1),
  ('Ana Lima',        'ana@megacore.com',     SHA2('ana123', 256),   1),
  ('Carlos Mendes',   'carlos@megacore.com',  SHA2('carlos123', 256), 2),
  ('Fernanda Rocha',  'fernanda@megacore.com', SHA2('fernanda123', 256), 2),
  ('Rita Costa',      'rita@megacore.com',    SHA2('rita123', 256),  3);

SET @maria     = (SELECT id_usuario FROM usuario WHERE nome = 'Maria Silva');
SET @joao      = (SELECT id_usuario FROM usuario WHERE nome = 'João Souza');
SET @ana       = (SELECT id_usuario FROM usuario WHERE nome = 'Ana Lima');
SET @carlos    = (SELECT id_usuario FROM usuario WHERE nome = 'Carlos Mendes');
SET @fernanda  = (SELECT id_usuario FROM usuario WHERE nome = 'Fernanda Rocha');
SET @rita      = (SELECT id_usuario FROM usuario WHERE nome = 'Rita Costa');

-- RF01: cadastro de equipamentos (todos nascem Bloqueados)
INSERT INTO equipamento (id_equipamento, versao_firmware, versao_software, id_cadastrador) VALUES
  ('EQP-001', 'FW 2.1.0', 'SW 5.3.2', @maria),
  ('EQP-002', 'FW 2.1.0', 'SW 5.3.2', @maria),
  ('EQP-003', 'FW 1.9.4', 'SW 5.2.0', @joao),
  ('EQP-004', 'FW 3.0.1', 'SW 6.0.0', @joao),
  ('EQP-005', 'FW 3.0.1', 'SW 6.0.0', @ana);

INSERT INTO inspecao (id_equipamento, medicao, id_inspetor, observacao) VALUES
  ('EQP-001', 15.50, @carlos,   'Inspeção inicial dentro da faixa'),
  ('EQP-002', 22.30, @carlos,   'Medição acima da tolerância'),
  ('EQP-003',  9.99, @fernanda, 'Medição logo abaixo do limite inferior'),
  ('EQP-004', 10.00, @fernanda, 'Limite inferior da faixa (borda)');

-- RF04 + RF05 (UC05): aprovações feitas pela qualidade (cargo Aprovador)
SET @id_insp = (SELECT MAX(id_inspecao) FROM inspecao WHERE id_equipamento = 'EQP-001');
UPDATE inspecao
    SET aprovada = 1,
        id_responsavel_alteracao = @rita,
        justificativa_alteracao = 'Medição conferida e aprovada pela qualidade'
  WHERE id_inspecao = @id_insp;

SET @id_insp = (SELECT MAX(id_inspecao) FROM inspecao WHERE id_equipamento = 'EQP-004');
UPDATE inspecao
    SET aprovada = 1,
        id_responsavel_alteracao = @rita,
        justificativa_alteracao = 'Borda inferior da faixa validada pela qualidade'
  WHERE id_inspecao = @id_insp;

-- EQP-004: segunda inspeção na borda superior, também aprovada -> continua Apto
INSERT INTO inspecao (id_equipamento, medicao, id_inspetor, observacao) VALUES
  ('EQP-004', 20.00, @fernanda, 'Limite superior da faixa (borda)');

SET @id_insp = (SELECT MAX(id_inspecao) FROM inspecao WHERE id_equipamento = 'EQP-004');
UPDATE inspecao
    SET aprovada = 1,
        id_responsavel_alteracao = @rita,
        justificativa_alteracao = 'Borda superior da faixa validada pela qualidade'
  WHERE id_inspecao = @id_insp;

-- RF04: reinspeções dentro da faixa, mas ainda sem aprovação
INSERT INTO inspecao (id_equipamento, medicao, id_inspetor, observacao) VALUES
  ('EQP-002', 18.00, @carlos,   'Reinspeção aguardando aprovação'),
  ('EQP-003', 14.00, @fernanda, 'Reinspeção aguardando aprovação');

-- RF04 + RF05: aprovação da reinspeção do EQP-002 (volta a Apto)
SET @id_insp = (SELECT MAX(id_inspecao) FROM inspecao WHERE id_equipamento = 'EQP-002');
UPDATE inspecao
    SET aprovada = 1,
        id_responsavel_alteracao = @rita,
        justificativa_alteracao = 'Aprovação após revisão da evidência de calibração'
  WHERE id_inspecao = @id_insp;

-- RF05 + RF06: correção de dado de inspeção (EQP-001, primeira inspeção)
SET @id_insp = (SELECT MIN(id_inspecao) FROM inspecao WHERE id_equipamento = 'EQP-001');
UPDATE inspecao
    SET medicao = 15.05,
        id_responsavel_alteracao = @rita,
        justificativa_alteracao = 'Correção de digitação da medição conforme planilha de bancada'
  WHERE id_inspecao = @id_insp;

-- RF05 + RF06: mudanças de versão (geram historico_equipamento)
UPDATE equipamento
    SET versao_firmware = 'FW 2.2.0',
        id_responsavel_alteracao = @ana,
        justificativa_alteracao = 'Atualização para corrigir falha de comunicação com o aplicativo'
  WHERE id_equipamento = 'EQP-001';

UPDATE equipamento
    SET versao_firmware = 'FW 1.9.5',
        versao_software = 'SW 5.4.0',
        id_responsavel_alteracao = @ana,
        justificativa_alteracao = 'Atualização conjunta para compatibilizar firmware e aplicativo'
  WHERE id_equipamento = 'EQP-003';

UPDATE equipamento
    SET versao_software = 'SW 6.1.0',
        id_responsavel_alteracao = @joao,
        justificativa_alteracao = 'Nova versão do aplicativo de configuração liberada pela engenharia'
  WHERE id_equipamento = 'EQP-004';

-- Inspeções após as mudanças de versão: cada registro guarda as versões vigentes
INSERT INTO inspecao (id_equipamento, medicao, id_inspetor, observacao) VALUES
  ('EQP-001', 17.20, @carlos,   'Reinspeção após atualização de firmware'),
  ('EQP-004', 25.00, @fernanda, 'Falha após atualização do aplicativo para SW 6.1.0');

SET @id_insp = (SELECT MAX(id_inspecao) FROM inspecao WHERE id_equipamento = 'EQP-001');
UPDATE inspecao
    SET aprovada = 1,
        id_responsavel_alteracao = @rita,
        justificativa_alteracao = 'Reinspeção aprovada com o novo firmware FW 2.2.0'
  WHERE id_inspecao = @id_insp;
