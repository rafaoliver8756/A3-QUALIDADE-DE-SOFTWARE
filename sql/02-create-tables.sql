USE equipcheck;

-- Perfis de acesso: separam quem cadastra, quem inspeciona e quem aprova
CREATE TABLE cargo (
  id_cargo  TINYINT UNSIGNED NOT NULL AUTO_INCREMENT,
  nome      ENUM('Cadastrador','Inspetor','Aprovador') NOT NULL,
  senha     CHAR(64)        NOT NULL,
  CONSTRAINT pk_cargo PRIMARY KEY (id_cargo),
  CONSTRAINT uq_cargo_nome UNIQUE (nome)
) ENGINE=InnoDB;

CREATE TABLE usuario (
  id_usuario  INT UNSIGNED NOT NULL AUTO_INCREMENT,
  nome        VARCHAR(100) NOT NULL,
  email       VARCHAR(120) NOT NULL,
  senha       CHAR(64)     NOT NULL,
  ativo       TINYINT      NOT NULL DEFAULT 1,
  id_cargo    TINYINT UNSIGNED NOT NULL,
  cadastrado_em TIMESTAMP   NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT pk_usuario PRIMARY KEY (id_usuario),
  CONSTRAINT fk_usuario_cargo FOREIGN KEY (id_cargo)
    REFERENCES cargo (id_cargo)
    ON UPDATE RESTRICT ON DELETE RESTRICT,
  CONSTRAINT uq_usuario_email UNIQUE (email),
  CONSTRAINT ck_usuario_nome CHECK (CHAR_LENGTH(TRIM(nome)) > 0),
  CONSTRAINT ck_usuario_email CHECK (CHAR_LENGTH(TRIM(email)) > 0)
) ENGINE=InnoDB;

-- RF01: equipamento com identificador único e versões obrigatórias
-- RF04: status atual
-- RF05: alteração de versão exige responsável + justificativa
CREATE TABLE equipamento (
  id_equipamento          VARCHAR(20)  NOT NULL,
  versao_firmware         VARCHAR(30)  NOT NULL,
  versao_software         VARCHAR(30)  NOT NULL,
  status                  ENUM('Apto','Bloqueado') NOT NULL DEFAULT 'Bloqueado',
  id_cadastrador          INT UNSIGNED NOT NULL,
  cadastrado_em           TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
  id_responsavel_alteracao INT UNSIGNED NULL,
  justificativa_alteracao TEXT         NULL,
  CONSTRAINT pk_equipamento PRIMARY KEY (id_equipamento),
  CONSTRAINT ck_equip_id CHECK (id_equipamento REGEXP '^EQP-[0-9]{3,}$'),
  CONSTRAINT ck_equip_firmware CHECK (CHAR_LENGTH(TRIM(versao_firmware)) > 0),
  CONSTRAINT ck_equip_software CHECK (CHAR_LENGTH(TRIM(versao_software)) > 0),
  CONSTRAINT fk_equip_cadastrador FOREIGN KEY (id_cadastrador)
    REFERENCES usuario (id_usuario)
    ON UPDATE RESTRICT ON DELETE RESTRICT,
  CONSTRAINT fk_equip_resp_alteracao FOREIGN KEY (id_responsavel_alteracao)
    REFERENCES usuario (id_usuario)
    ON UPDATE RESTRICT ON DELETE RESTRICT
) ENGINE=InnoDB;

-- RF02: medição numérica | RF03: classificação pela faixa 10 a 20
-- RF06: versões de firmware e software associadas a cada registro
CREATE TABLE inspecao (
  id_inspecao             BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  id_equipamento          VARCHAR(20)     NOT NULL,
  medicao                 DECIMAL(8,2)    NOT NULL,
  -- RF03: atributo derivado, calculado na leitura
  classificacao           ENUM('Apto','Bloqueado')
                          GENERATED ALWAYS AS (
                            IF(medicao BETWEEN 10.00 AND 20.00, 'Apto', 'Bloqueado')
                          ) VIRTUAL,
  -- RF04: só uma inspeção aprovada devolve o equipamento a Apto
  aprovada                TINYINT         NOT NULL DEFAULT 0,
  id_inspetor             INT UNSIGNED    NOT NULL,
  id_aprovador            INT UNSIGNED    NULL,
  observacao              TEXT            NULL,

  versao_firmware         VARCHAR(30)     NOT NULL DEFAULT '',
  versao_software         VARCHAR(30)     NOT NULL DEFAULT '',
  data_hora               TIMESTAMP(6)    NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
  -- Parâmetros da operação (RF05): preenchidos no UPDATE que altera medição,
  id_responsavel_alteracao INT UNSIGNED   NULL,
  justificativa_alteracao TEXT            NULL,
  CONSTRAINT pk_inspecao PRIMARY KEY (id_inspecao),
  CONSTRAINT fk_inspecao_equip FOREIGN KEY (id_equipamento)
    REFERENCES equipamento (id_equipamento)
    ON UPDATE RESTRICT ON DELETE RESTRICT,
  CONSTRAINT fk_inspecao_inspetor FOREIGN KEY (id_inspetor)
    REFERENCES usuario (id_usuario)
    ON UPDATE RESTRICT ON DELETE RESTRICT,
  CONSTRAINT fk_inspecao_aprovador FOREIGN KEY (id_aprovador)
    REFERENCES usuario (id_usuario)
    ON UPDATE RESTRICT ON DELETE RESTRICT,
  CONSTRAINT fk_inspecao_resp_alteracao FOREIGN KEY (id_responsavel_alteracao)
    REFERENCES usuario (id_usuario)
    ON UPDATE RESTRICT ON DELETE RESTRICT,
  CONSTRAINT ck_insp_aprovada CHECK (aprovada IN (0, 1)),
  CONSTRAINT ck_insp_versoes CHECK (CHAR_LENGTH(versao_firmware) > 0
                                    AND CHAR_LENGTH(versao_software) > 0),
  INDEX idx_inspecao_equip_data (id_equipamento, data_hora)
) ENGINE=InnoDB;

-- RF06: histórico de mudanças
CREATE TABLE historico_equipamento (
  id_historico      BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  id_equipamento    VARCHAR(20)     NOT NULL,
  firmware_anterior VARCHAR(30)     NULL,
  software_anterior VARCHAR(30)     NULL,
  firmware_novo     VARCHAR(30)     NOT NULL,
  software_novo     VARCHAR(30)     NOT NULL,
  id_usuario        INT UNSIGNED    NOT NULL,
  justificativa     TEXT            NOT NULL,
  data_hora         TIMESTAMP(6)    NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
  CONSTRAINT pk_hist_equip PRIMARY KEY (id_historico),
  CONSTRAINT fk_hist_equip FOREIGN KEY (id_equipamento)
    REFERENCES equipamento (id_equipamento)
    ON UPDATE RESTRICT ON DELETE RESTRICT,
  CONSTRAINT fk_hist_equip_usuario FOREIGN KEY (id_usuario)
    REFERENCES usuario (id_usuario)
    ON UPDATE RESTRICT ON DELETE RESTRICT,
  INDEX idx_hist_equip (id_equipamento, data_hora)
) ENGINE=InnoDB;

CREATE TABLE historico_inspecao (
  id_historico      BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  id_inspecao       BIGINT UNSIGNED NOT NULL,
  medicao_anterior  DECIMAL(8,2)    NOT NULL,
  medicao_nova      DECIMAL(8,2)     NOT NULL,
  aprovada_anterior TINYINT         NOT NULL,
  aprovada_nova     TINYINT         NOT NULL,
  observacao_nova   TEXT            NULL,
  id_usuario        INT UNSIGNED    NOT NULL,
  justificativa     TEXT            NOT NULL,
  data_hora         TIMESTAMP(6)    NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
  CONSTRAINT pk_hist_insp PRIMARY KEY (id_historico),
  CONSTRAINT fk_hist_insp FOREIGN KEY (id_inspecao)
    REFERENCES inspecao (id_inspecao)
    ON UPDATE RESTRICT ON DELETE RESTRICT,
  CONSTRAINT fk_hist_insp_usuario FOREIGN KEY (id_usuario)
    REFERENCES usuario (id_usuario)
    ON UPDATE RESTRICT ON DELETE RESTRICT,
  INDEX idx_hist_insp (id_inspecao, data_hora)
) ENGINE=InnoDB;
