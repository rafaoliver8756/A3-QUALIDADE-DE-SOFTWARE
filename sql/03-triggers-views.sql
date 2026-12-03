USE equipcheck;

DELIMITER $$
CREATE TRIGGER trg_equip_bi
BEFORE INSERT ON equipamento
FOR EACH ROW
BEGIN
  DECLARE v_cargo VARCHAR(20);
  SELECT c.nome INTO v_cargo
    FROM usuario u JOIN cargo c ON c.id_cargo = u.id_cargo
    WHERE u.id_usuario = NEW.id_cadastrador AND u.ativo = 1;

  IF v_cargo IS NULL OR v_cargo <> 'Cadastrador' THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Somente usuário com cargo Cadastrador pode cadastrar equipamentos.';
  END IF;
END$$

CREATE TRIGGER trg_equip_ai
AFTER INSERT ON equipamento
FOR EACH ROW
BEGIN
  INSERT INTO historico_equipamento
    (id_equipamento, firmware_anterior, software_anterior,
      firmware_novo, software_novo, id_usuario, justificativa)
  VALUES
    (NEW.id_equipamento, NULL, NULL,
      NEW.versao_firmware, NEW.versao_software, NEW.id_cadastrador,
      'Cadastro inicial do equipamento');
END$$

CREATE TRIGGER trg_equip_bu
BEFORE UPDATE ON equipamento
FOR EACH ROW
BEGIN
  DECLARE v_cargo VARCHAR(20);

  IF NOT (NEW.versao_firmware <=> OLD.versao_firmware)
      OR NOT (NEW.versao_software <=> OLD.versao_software) THEN
    SELECT c.nome INTO v_cargo
      FROM usuario u JOIN cargo c ON c.id_cargo = u.id_cargo
      WHERE u.id_usuario = NEW.id_responsavel_alteracao AND u.ativo = 1;

    IF v_cargo IS NULL OR v_cargo <> 'Cadastrador' THEN
      SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Somente usuário com cargo Cadastrador pode alterar versões.';
    END IF;

    -- RF05: mudança de versão exige responsável e justificativa novos
    IF NEW.id_responsavel_alteracao IS NULL
        OR NEW.justificativa_alteracao IS NULL
        OR CHAR_LENGTH(TRIM(NEW.justificativa_alteracao)) < 10
        OR (NEW.justificativa_alteracao <=> OLD.justificativa_alteracao) THEN
      SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Alteração de versão exige responsavel_alteracao e justificativa_alteracao (mín. 10 caracteres, nova a cada alteração).';
    END IF;
  END IF;
END$$

CREATE TRIGGER trg_equip_au
AFTER UPDATE ON equipamento
FOR EACH ROW
BEGIN
  IF NOT (NEW.versao_firmware <=> OLD.versao_firmware)
      OR NOT (NEW.versao_software <=> OLD.versao_software) THEN
    INSERT INTO historico_equipamento
      (id_equipamento, firmware_anterior, software_anterior,
        firmware_novo, software_novo, id_usuario, justificativa)
    VALUES
      (NEW.id_equipamento, OLD.versao_firmware, OLD.versao_software,
        NEW.versao_firmware, NEW.versao_software,
        NEW.id_responsavel_alteracao, NEW.justificativa_alteracao);
  END IF;
END$$

CREATE TRIGGER trg_equip_bd
BEFORE DELETE ON equipamento
FOR EACH ROW
BEGIN
  SIGNAL SQLSTATE '45000'
    SET MESSAGE_TEXT = 'Equipamentos não podem ser excluídos (histórico preservado).';
END$$

CREATE TRIGGER trg_insp_bi
BEFORE INSERT ON inspecao
FOR EACH ROW
BEGIN
  DECLARE v_fw VARCHAR(30) DEFAULT NULL;
  DECLARE v_sw VARCHAR(30) DEFAULT NULL;
  DECLARE v_cargo VARCHAR(20);

  SELECT versao_firmware, versao_software
    INTO v_fw, v_sw
    FROM equipamento
    WHERE id_equipamento = NEW.id_equipamento;

  IF v_fw IS NULL THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Equipamento não cadastrado: registre o equipamento antes da inspeção.';
  END IF;

  SELECT c.nome INTO v_cargo
    FROM usuario u JOIN cargo c ON c.id_cargo = u.id_cargo
    WHERE u.id_usuario = NEW.id_inspetor AND u.ativo = 1;

  IF v_cargo IS NULL OR v_cargo <> 'Inspetor' THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Somente usuário com cargo Inspetor pode registrar inspeções.';
  END IF;

  -- UC05/RF05: a aprovação é uma etapa separada, feita depois por um Aprovador
  IF NEW.aprovada <> 0 THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'A inspeção é registrada sem aprovação; aprove depois com um usuário Aprovador.';
  END IF;

  -- RF06: versões vigentes e data/hora sempre definidas pelo banco
  SET NEW.versao_firmware = v_fw;
  SET NEW.versao_software = v_sw;
  SET NEW.data_hora = CURRENT_TIMESTAMP(6);
  SET NEW.id_responsavel_alteracao = NULL;
  SET NEW.justificativa_alteracao = NULL;
END$$

CREATE TRIGGER trg_insp_ai
AFTER INSERT ON inspecao
FOR EACH ROW
BEGIN
  -- RF03/RF04: fora da faixa bloqueia; dentro da faixa não muda o status
  IF NOT (NEW.medicao BETWEEN 10.00 AND 20.00) THEN
    UPDATE equipamento SET status = 'Bloqueado'
      WHERE id_equipamento = NEW.id_equipamento;
  END IF;
END$$

CREATE TRIGGER trg_insp_bu
BEFORE UPDATE ON inspecao
FOR EACH ROW
BEGIN
  DECLARE v_cargo VARCHAR(20);

  IF NOT (NEW.id_equipamento <=> OLD.id_equipamento)
      OR NOT (NEW.id_inspetor <=> OLD.id_inspetor)
      OR NOT (NEW.data_hora <=> OLD.data_hora)
      OR NOT (NEW.versao_firmware <=> OLD.versao_firmware)
      OR NOT (NEW.versao_software <=> OLD.versao_software) THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Somente medicao, aprovada e observacao podem ser alteradas em uma inspecao.';
  END IF;

  IF NOT (NEW.medicao <=> OLD.medicao)
      OR NOT (NEW.aprovada <=> OLD.aprovada)
      OR NOT (NEW.observacao <=> OLD.observacao) THEN

    SELECT c.nome INTO v_cargo
      FROM usuario u JOIN cargo c ON c.id_cargo = u.id_cargo
      WHERE u.id_usuario = NEW.id_responsavel_alteracao AND u.ativo = 1;

    IF v_cargo IS NULL OR v_cargo <> 'Aprovador' THEN
      SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Somente usuário com cargo Aprovador pode corrigir ou aprovar inspeções.';
    END IF;

    IF NEW.aprovada = 1 AND OLD.aprovada = 0 THEN
      SET NEW.id_aprovador = NEW.id_responsavel_alteracao;
    END IF;

    -- RF05: alteração de dados da inspeção exige responsável e justificativa novos
    IF NEW.justificativa_alteracao IS NULL
        OR CHAR_LENGTH(TRIM(NEW.justificativa_alteracao)) < 10
        OR (NEW.justificativa_alteracao <=> OLD.justificativa_alteracao) THEN
      SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Alteração de inspeção exige responsavel_alteracao e justificativa_alteracao (mín. 10 caracteres, nova a cada alteração).';
    END IF;
  END IF;
END$$

CREATE TRIGGER trg_insp_au
AFTER UPDATE ON inspecao
FOR EACH ROW
BEGIN
  IF NOT (NEW.medicao <=> OLD.medicao)
      OR NOT (NEW.aprovada <=> OLD.aprovada)
      OR NOT (NEW.observacao <=> OLD.observacao) THEN

    INSERT INTO historico_inspecao
      (id_inspecao, medicao_anterior, medicao_nova,
        aprovada_anterior, aprovada_nova, observacao_nova,
        id_usuario, justificativa)
    VALUES
      (NEW.id_inspecao, OLD.medicao, NEW.medicao,
        OLD.aprovada, NEW.aprovada, NEW.observacao,
        NEW.id_responsavel_alteracao, NEW.justificativa_alteracao);

    IF NEW.id_inspecao = (SELECT MAX(i.id_inspecao)
                            FROM inspecao i
                            WHERE i.id_equipamento = NEW.id_equipamento) THEN
      IF NOT (NEW.medicao BETWEEN 10.00 AND 20.00) THEN
        UPDATE equipamento SET status = 'Bloqueado'
          WHERE id_equipamento = NEW.id_equipamento;
      ELSEIF NEW.aprovada = 1 THEN
        UPDATE equipamento SET status = 'Apto'
          WHERE id_equipamento = NEW.id_equipamento;
      ELSEIF OLD.aprovada = 1 THEN
        -- RF04: aprovação revogada -> o equipamento volta a Bloqueado
        UPDATE equipamento SET status = 'Bloqueado'
          WHERE id_equipamento = NEW.id_equipamento;
      END IF;
    END IF;
  END IF;
END$$

CREATE TRIGGER trg_insp_bd
BEFORE DELETE ON inspecao
FOR EACH ROW
BEGIN
  SIGNAL SQLSTATE '45000'
    SET MESSAGE_TEXT = 'Inspeções não podem ser excluídas (histórico preservado).';
END$$

CREATE TRIGGER trg_hist_equip_bu BEFORE UPDATE ON historico_equipamento
FOR EACH ROW
BEGIN
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'historico_equipamento é somente inserção.';
END$$

CREATE TRIGGER trg_hist_equip_bd BEFORE DELETE ON historico_equipamento
FOR EACH ROW
BEGIN
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'historico_equipamento é somente inserção.';
END$$

CREATE TRIGGER trg_hist_insp_bu BEFORE UPDATE ON historico_inspecao
FOR EACH ROW
BEGIN
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'historico_inspecao é somente inserção.';
END$$

CREATE TRIGGER trg_hist_insp_bd BEFORE DELETE ON historico_inspecao
FOR EACH ROW
BEGIN
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'historico_inspecao é somente inserção.';
END$$

DELIMITER ;

CREATE OR REPLACE VIEW v_status_atual_equipamento AS
SELECT e.id_equipamento,
        e.versao_firmware,
        e.versao_software,
        e.status            AS status_atual,
        i.medicao           AS ultima_medicao,
        i.classificacao     AS ultima_classificacao,
        i.aprovada          AS ultima_aprovada,
        uc.nome             AS ultimo_inspetor,
        cc.nome             AS cargo_inspetor,
        ua.nome             AS ultimo_aprovador,
        ca.nome             AS cargo_aprovador,
        i.data_hora         AS ultima_inspecao
FROM equipamento e
LEFT JOIN inspecao i
  ON i.id_inspecao = (
        SELECT i2.id_inspecao
        FROM inspecao i2
        WHERE i2.id_equipamento = e.id_equipamento
        ORDER BY i2.id_inspecao DESC
        LIMIT 1
      )
LEFT JOIN usuario uc ON uc.id_usuario = i.id_inspetor
LEFT JOIN cargo cc   ON cc.id_cargo = uc.id_cargo
LEFT JOIN usuario ua ON ua.id_usuario = i.id_aprovador
LEFT JOIN cargo ca   ON ca.id_cargo = ua.id_cargo;
