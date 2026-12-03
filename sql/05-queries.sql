USE equipcheck;

-- 1) Situação atual de cada equipamento (view)  [RF01, RF03, RF04]
SELECT * FROM v_status_atual_equipamento ORDER BY id_equipamento;

-- 2) Inspeções com o equipamento, inspetor e as versões vigentes na época  [RF02, RF03, RF06]  (JOIN)
SELECT i.id_inspecao, e.id_equipamento, i.medicao, i.classificacao,
        i.aprovada, u.nome AS inspetor, c.nome AS cargo,
        i.versao_firmware, i.versao_software, i.data_hora
FROM inspecao i
JOIN equipamento e ON e.id_equipamento = i.id_equipamento
JOIN usuario u ON u.id_usuario = i.id_inspetor
JOIN cargo c ON c.id_cargo = u.id_cargo
ORDER BY e.id_equipamento, i.id_inspecao;

-- 3) Equipamentos hoje Bloqueados com a última inspeção  [RF04]
SELECT id_equipamento, status_atual, ultima_medicao, ultima_classificacao, ultima_aprovada
FROM v_status_atual_equipamento
WHERE status_atual = 'Bloqueado';

-- 4) Resumo de inspeções por equipamento  [RF02]  (GROUP BY)
SELECT e.id_equipamento,
        COUNT(i.id_inspecao) AS total_inspecoes,
        MIN(i.medicao)       AS menor_medicao,
        MAX(i.medicao)       AS maior_medicao,
        ROUND(AVG(i.medicao), 2) AS media_medicao
FROM equipamento e
LEFT JOIN inspecao i ON i.id_equipamento = e.id_equipamento
GROUP BY e.id_equipamento
ORDER BY e.id_equipamento;

-- 5) Quantidade de inspeções por classificação  [RF03]  (GROUP BY)
SELECT classificacao, COUNT(*) AS total
FROM inspecao
GROUP BY classificacao;

-- 6) Equipamentos que nunca foram inspecionados  [RF04]  (LEFT JOIN)
SELECT e.id_equipamento, e.status
FROM equipamento e
LEFT JOIN inspecao i ON i.id_equipamento = e.id_equipamento
WHERE i.id_inspecao IS NULL;

-- 7) Histórico de mudanças de versão (inclui o cadastro inicial)  [RF05, RF06]
SELECT h.id_equipamento, h.firmware_anterior, h.firmware_novo,
        h.software_anterior, h.software_novo,
        u.nome AS responsavel, cg.nome AS cargo, h.justificativa, h.data_hora
FROM historico_equipamento h
JOIN usuario u ON u.id_usuario = h.id_usuario
JOIN cargo cg ON cg.id_cargo = u.id_cargo
ORDER BY h.id_equipamento, h.id_historico;

-- 8) Equipamentos com mais de uma mudança de versão registrada  [RF06]  (HAVING)
SELECT id_equipamento, COUNT(*) AS registros
FROM historico_equipamento
GROUP BY id_equipamento
HAVING COUNT(*) > 1;

-- 9) Correções de inspeção com as versões associadas (via JOIN)  [RF05, RF06]
SELECT hi.id_historico, i.id_equipamento, hi.medicao_anterior, hi.medicao_nova,
        hi.aprovada_anterior, hi.aprovada_nova, i.versao_firmware, i.versao_software,
        u.nome AS responsavel, cg.nome AS cargo, hi.justificativa, hi.data_hora
FROM historico_inspecao hi
JOIN inspecao i ON i.id_inspecao = hi.id_inspecao
JOIN usuario u ON u.id_usuario = hi.id_usuario
JOIN cargo cg ON cg.id_cargo = u.id_cargo
ORDER BY hi.id_historico;

-- 10) Inspeções fora da faixa por combinação de versões  [RF06, cenário do relato]  (GROUP BY)
SELECT i.versao_firmware, i.versao_software,
        COUNT(*) AS total_inspecoes,
        SUM(i.classificacao = 'Bloqueado') AS fora_da_faixa
FROM inspecao i
GROUP BY i.versao_firmware, i.versao_software
ORDER BY fora_da_faixa DESC, total_inspecoes DESC;

-- 11) Equipamentos hoje Aptos que já estiveram Bloqueados  [RF04]  (subconsulta)
SELECT e.id_equipamento
FROM equipamento e
WHERE e.status = 'Apto'
  AND EXISTS (SELECT 1 FROM inspecao i
                WHERE i.id_equipamento = e.id_equipamento
                  AND i.classificacao = 'Bloqueado');

-- 12) Reconstrução da linha do tempo de um equipamento  [RF06]  (UNION ALL)
--     Troque 'EQP-002' pelo equipamento desejado.
SELECT i.data_hora, 'Inspeção' AS evento,
        CONCAT('Medição ', i.medicao, ' (', i.classificacao, '), aprovada=', i.aprovada,
              ', por ', ui.nome, ' (', ci.nome, ')',
              ', FW ', i.versao_firmware, ' / SW ', i.versao_software) AS detalhe
FROM inspecao i
JOIN usuario ui ON ui.id_usuario = i.id_inspetor
JOIN cargo ci ON ci.id_cargo = ui.id_cargo
WHERE i.id_equipamento = 'EQP-002'
UNION ALL
SELECT hi.data_hora, 'Correção de inspeção',
        CONCAT('Medição ', hi.medicao_anterior, ' -> ', hi.medicao_nova,
              ', aprovada ', hi.aprovada_anterior, ' -> ', hi.aprovada_nova,
              ', por ', uh.nome, ': ', hi.justificativa)
FROM historico_inspecao hi
JOIN inspecao i2 ON i2.id_inspecao = hi.id_inspecao
JOIN usuario uh ON uh.id_usuario = hi.id_usuario
WHERE i2.id_equipamento = 'EQP-002'
UNION ALL
SELECT he.data_hora, 'Mudança de versão',
        CONCAT('FW ', COALESCE(he.firmware_anterior, '-'), ' -> ', he.firmware_novo,
              ', SW ', COALESCE(he.software_anterior, '-'), ' -> ', he.software_novo,
              ', por ', ue.nome, ': ', he.justificativa)
FROM historico_equipamento he
JOIN usuario ue ON ue.id_usuario = he.id_usuario
WHERE he.id_equipamento = 'EQP-002'
ORDER BY data_hora;