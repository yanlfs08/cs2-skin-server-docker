CREATE DATABASE IF NOT EXISTS cs2skins CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE cs2skins;

-- Tabela principal de skins por arma (usada pelo WeaponPaints)
CREATE TABLE IF NOT EXISTS `wp_player_skins` (
  `steamid`              varchar(64)  NOT NULL,
  `weapon_defindex`      smallint(6)  NOT NULL,
  `weapon_paint_id`      int(11)      NOT NULL DEFAULT 0,
  `weapon_wear`          float        NOT NULL DEFAULT 0,
  `weapon_seed`          int(11)      NOT NULL DEFAULT 0,
  `weapon_stattrak`      tinyint(1)   NOT NULL DEFAULT 0,
  `weapon_stattrak_count` int(11)     NOT NULL DEFAULT 0,
  `weapon_nametag`       varchar(255) NOT NULL DEFAULT '',
  PRIMARY KEY (`steamid`, `weapon_defindex`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Faca equipada pelo jogador
CREATE TABLE IF NOT EXISTS `wp_player_knife` (
  `steamid` varchar(64) NOT NULL,
  `knife`   varchar(64) NOT NULL DEFAULT 'weapon_knife',
  PRIMARY KEY (`steamid`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Luvas equipadas pelo jogador
CREATE TABLE IF NOT EXISTS `wp_player_gloves` (
  `steamid`         varchar(64) NOT NULL,
  `weapon_defindex` smallint(6) NOT NULL DEFAULT 0,
  `weapon_paint_id` int(11)     NOT NULL DEFAULT 0,
  `weapon_wear`     float       NOT NULL DEFAULT 0,
  `weapon_seed`     int(11)     NOT NULL DEFAULT 0,
  PRIMARY KEY (`steamid`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Agentes (CT e T)
CREATE TABLE IF NOT EXISTS `wp_player_agents` (
  `steamid`  varchar(64) NOT NULL,
  `agent_ct` varchar(64) NOT NULL DEFAULT '',
  `agent_t`  varchar(64) NOT NULL DEFAULT '',
  PRIMARY KEY (`steamid`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
