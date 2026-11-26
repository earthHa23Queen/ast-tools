-- ============================================================
-- drop_index
--
-- create/index.sql で作成したインデックスを削除する。
-- 索引名は index.sql と1対1で対応させること
-- （追加・改名した場合は、こちらも必ず更新する）。
--
-- テーブルを DROP すれば付随するインデックスも消えるが、
-- 索引だけを張り直したい場合のために個別の削除を用意する。
-- ============================================================

-- ------------------------------------------------------------
-- source_file_level_cleaner
-- ------------------------------------------------------------
DROP INDEX IF EXISTS idx_sfc_file;
DROP INDEX IF EXISTS idx_sfc_class;
DROP INDEX IF EXISTS idx_sfc_import;

-- ------------------------------------------------------------
-- method_level_cleaner
-- ------------------------------------------------------------
DROP INDEX IF EXISTS idx_mlc_kind;
DROP INDEX IF EXISTS idx_mlc_method;
DROP INDEX IF EXISTS idx_mlc_coord;
DROP INDEX IF EXISTS idx_mlc_type;

-- ------------------------------------------------------------
-- field_level_cleaner
-- ------------------------------------------------------------
DROP INDEX IF EXISTS idx_flc_kind;
DROP INDEX IF EXISTS idx_flc_param;
DROP INDEX IF EXISTS idx_flc_field;
DROP INDEX IF EXISTS idx_flc_root;

-- ------------------------------------------------------------
-- type_level_cleaner
-- ------------------------------------------------------------
DROP INDEX IF EXISTS idx_tlc_fqn;
DROP INDEX IF EXISTS idx_tlc_name;
DROP INDEX IF EXISTS idx_tlc_ref;

-- ------------------------------------------------------------
-- object_level_cleaner
-- ------------------------------------------------------------
DROP INDEX IF EXISTS idx_olc_root;
DROP INDEX IF EXISTS idx_olc_parent;
DROP INDEX IF EXISTS idx_olc_node;
DROP INDEX IF EXISTS idx_olc_owner;
DROP INDEX IF EXISTS idx_olc_typefqn;

-- ------------------------------------------------------------
-- カタログ
-- ------------------------------------------------------------
DROP INDEX IF EXISTS idx_x_leaf;
DROP INDEX IF EXISTS idx_x_edge;
DROP INDEX IF EXISTS idx_x_id;
DROP INDEX IF EXISTS idx_y_root;
DROP INDEX IF EXISTS idx_z_kind;

-- ------------------------------------------------------------
-- マスタ
-- ------------------------------------------------------------
DROP INDEX IF EXISTS idx_lang_model;
DROP INDEX IF EXISTS idx_xrank;
DROP INDEX IF EXISTS idx_quota;
DROP INDEX IF EXISTS idx_zx;

-- ------------------------------------------------------------
-- オラクルのマスタ
-- ------------------------------------------------------------
DROP INDEX IF EXISTS idx_ovoc_id;
DROP INDEX IF EXISTS idx_ovoc_type;
DROP INDEX IF EXISTS idx_oobsrel;

-- ------------------------------------------------------------
-- テスト仕様書・スナップショット
-- ------------------------------------------------------------
DROP INDEX IF EXISTS idx_spec_target;
DROP INDEX IF EXISTS idx_spec_axis;
DROP INDEX IF EXISTS idx_snapc_axis;
DROP INDEX IF EXISTS idx_snapi_target;


DROP INDEX IF EXISTS idx_spec_data_target;
DROP INDEX IF EXISTS idx_spec_data_axis;
DROP INDEX IF EXISTS idx_tdi_case_data;