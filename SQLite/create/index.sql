-- ============================================================
-- no.30 index
--
-- ビューが結合・絞り込みに使う列へインデックスを張る。
--
-- 方針
--   ・SQLiteはビューを実体化しないため、ビューを何段重ねても
--     最終的には実テーブルの列へ到達する。インデックスはそこで効く。
--   ・行種別の判別（rowType / rowKind / fieldKind など）は
--     ほぼ全てのビューで使われるため、複合インデックスの先頭に置く。
--   ・結合キー（filePath / className / process1 / fqn / rootId）を優先する。
-- ============================================================

-- ------------------------------------------------------------
-- source_file_level_cleaner
-- ------------------------------------------------------------
CREATE INDEX IF NOT EXISTS idx_sfc_file
    ON source_file_level_cleaner (filePath);

CREATE INDEX IF NOT EXISTS idx_sfc_class
    ON source_file_level_cleaner (className, filePath);

CREATE INDEX IF NOT EXISTS idx_sfc_import
    ON source_file_level_cleaner (importIndex, filePath);

-- ------------------------------------------------------------
-- method_level_cleaner
-- ------------------------------------------------------------
CREATE INDEX IF NOT EXISTS idx_mlc_kind
    ON method_level_cleaner (rowType, rowKind);

CREATE INDEX IF NOT EXISTS idx_mlc_method
    ON method_level_cleaner (rowType, rowKind, filePath, className, process1);

CREATE INDEX IF NOT EXISTS idx_mlc_coord
    ON method_level_cleaner (filePath, className, process1, process2);

CREATE INDEX IF NOT EXISTS idx_mlc_type
    ON method_level_cleaner (rowKind, className, refKind);

-- ------------------------------------------------------------
-- field_level_cleaner
-- ------------------------------------------------------------
CREATE INDEX IF NOT EXISTS idx_flc_kind
    ON field_level_cleaner (fieldKind);

CREATE INDEX IF NOT EXISTS idx_flc_param
    ON field_level_cleaner (fieldKind, filePath, className, process1, argIndex);

CREATE INDEX IF NOT EXISTS idx_flc_field
    ON field_level_cleaner (fieldKind, filePath, className, fieldName);

CREATE INDEX IF NOT EXISTS idx_flc_root
    ON field_level_cleaner (objectRootId);

-- ------------------------------------------------------------
-- type_level_cleaner
-- ------------------------------------------------------------
CREATE INDEX IF NOT EXISTS idx_tlc_fqn
    ON type_level_cleaner (fqn);

CREATE INDEX IF NOT EXISTS idx_tlc_name
    ON type_level_cleaner (filePath, typeName);

CREATE INDEX IF NOT EXISTS idx_tlc_ref
    ON type_level_cleaner (refKind, refFqn);

-- ------------------------------------------------------------
-- object_level_cleaner
-- ------------------------------------------------------------
CREATE INDEX IF NOT EXISTS idx_olc_root
    ON object_level_cleaner (rootId, depth);

CREATE INDEX IF NOT EXISTS idx_olc_parent
    ON object_level_cleaner (parentNodeId);

CREATE INDEX IF NOT EXISTS idx_olc_node
    ON object_level_cleaner (nodeId);

CREATE INDEX IF NOT EXISTS idx_olc_owner
    ON object_level_cleaner (ownerKind, filePath, className, process1, argIndex);

CREATE INDEX IF NOT EXISTS idx_olc_typefqn
    ON object_level_cleaner (typeState, typeFqn);

-- ------------------------------------------------------------
-- カタログ
-- ------------------------------------------------------------
CREATE INDEX IF NOT EXISTS idx_x_leaf
    ON mirror_x_axis (root_id, leaf_id);

CREATE INDEX IF NOT EXISTS idx_x_edge
    ON mirror_x_axis (leaf_id, leaf_edge_id);

CREATE INDEX IF NOT EXISTS idx_x_id
    ON mirror_x_axis (x_id);

CREATE INDEX IF NOT EXISTS idx_y_root
    ON mirror_y_axis (root_id, y_id);

CREATE INDEX IF NOT EXISTS idx_z_kind
    ON mirror_z_axis (z_kind, z_id);

-- ------------------------------------------------------------
-- マスタ
-- ------------------------------------------------------------
CREATE INDEX IF NOT EXISTS idx_lang_model
    ON lang_data_models (language, data_model);

CREATE INDEX IF NOT EXISTS idx_xrank
    ON x_axis_rank (conv_model, quality_id, rank);

CREATE INDEX IF NOT EXISTS idx_quota
    ON quality_level_quota (quality_level, conv_model, quality_id);

CREATE INDEX IF NOT EXISTS idx_zx
    ON z_x_element (z_id);

-- ------------------------------------------------------------
-- オラクルのマスタ
-- ------------------------------------------------------------
CREATE INDEX IF NOT EXISTS idx_ovoc_id
    ON oracle_vocabulary (vocab_id);

CREATE INDEX IF NOT EXISTS idx_ovoc_type
    ON oracle_vocabulary (vocab_type, vocab_id);

CREATE INDEX IF NOT EXISTS idx_oobsrel
    ON oracle_observation_relation (observation_id, relation_id);

-- ------------------------------------------------------------
-- テスト仕様書・スナップショット
-- ------------------------------------------------------------
CREATE INDEX IF NOT EXISTS idx_spec_target
    ON test_spec (targetId);

CREATE INDEX IF NOT EXISTS idx_spec_axis
    ON test_spec (targetId, 観点ID_X, 観点ID_Y, 観点ID_Z);

CREATE INDEX IF NOT EXISTS idx_snapc_axis
    ON test_spec_validation_candidates (axis, mirrorId);

CREATE INDEX IF NOT EXISTS idx_snapi_target
    ON test_spec_validation_inputs (targetId, axis, mirrorId);

-- test_spec_oracle_line（CaseNo, columnKind, lineNo）と
-- test_spec_validation_oracle_candidates（targetId, observationId）は、
-- 主キーの索引で足りるため、個別のインデックスは張らない。

CREATE INDEX IF NOT EXISTS idx_spec_data_target
    ON test_spec_data (targetId);

CREATE INDEX IF NOT EXISTS idx_spec_data_axis
    ON test_spec_data (targetId, 観点ID_X, 観点ID_Y, 観点ID_Z);

CREATE INDEX IF NOT EXISTS idx_tdi_case_data
    ON test_data_instruction (CaseNo, dataId);
