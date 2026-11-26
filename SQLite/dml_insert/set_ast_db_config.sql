-- ============================================================
-- no.45 set_ast_db_config
--
-- config.json の値を ast_db_config へ投入する。
-- シェル（setConfig.sh）が :quality_level 等のパラメータを渡して実行する。
--
-- 実行のたびに全件を入れ替える（設定値は常に config.json が正）。
--
-- 注意
--   quality_level は、プロンプト側の {{PROJECT_QUALITY_LEVEL}} と
--   同じ config.json から供給される。
--   DB側とプロンプト側で値がずれると、
--   「候補は水準5で絞られているのに、プロンプトには水準8と書かれている」
--   という状態が起こり得るため、必ず同じ実行で反映させること。
--
-- project_info_files
--   JSON の配列の文字列のまま持つ。setConfig.sh は、パスの空白・引用符で引数が壊れないよう
--   16進のリテラル（x'...'。BLOB）で渡すため、ここで TEXT に戻す。
--   packageTestSpecInput.sh が json_each で展開し、
--   各ファイルをアーカイブの project/ にコピーする。空のときは、そのシェルが警告を表示して続行する。
--
-- scope
--   'global' … 全言語共通
--   言語名   … その言語のみ（v_config で global より優先される）
-- ============================================================

DELETE FROM ast_db_config;

INSERT INTO ast_db_config (config_key, scope, config_value, value_type, memo)
VALUES
    ('quality_level',    'global', :quality_level,    'integer', 'プロジェクト品質要求水準（1〜9）'),
    ('target_language',  'global', :target_language,  'string',  '解析対象言語'),
    ('dto_expand_depth', 'global', COALESCE(:dto_expand_depth, 8), 'integer', '型ツリーの展開上限（未指定は8）'),
    ('case_no_prefix',        'global', COALESCE(:case_no_prefix, 'TEMP'),  'string',  'CaseNoのシステムID（未設定はTEMP。CaseNoはテスト仕様書の取込時にSQLが採番する）'),
    ('file_volume_min',       'global', COALESCE(:file_volume_min, 1),      'integer', 'FILEの容量の既定の下限（バイト）'),
    ('file_volume_max',       'global', COALESCE(:file_volume_max, 102400), 'integer', 'FILEの容量の既定の上限（バイト。既定は100KB）'),
    ('project_info_files',    'global', COALESCE(CAST(:project_info_files AS TEXT), '[]'), 'json',    'AIに渡すプロジェクト情報のファイル一覧（config.json の projectInfoFiles。READMEを含む絶対パスの配列。未指定は空）')
;
