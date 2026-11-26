-- ============================================================
-- no.114 v_axis_z（L4b 軸の適用）
--
-- 入力値ごとに、Z 軸の候補（観点）を返す。z_kind を付けて区別する。
--
-- z_kind
--   確定型     … 適用可否も要素も決定論。
--   確定型文脈 … 適用可否のみ AI が判断する（対象がCSVかどうかなど）。
--   判断型     … AI が選んだものだけを仕様に残す。
--
-- 候補の範囲
--   入力の convModel と、Z の group_id の対応表（下記 m）で絞る。
--   この対応表は暫定であり、カタログの整理に合わせて直す前提。
--   対応表に無い組み合わせは候補にならない。
--
--   ・filetype 系の group は convModel = 'FILE' に対応づけている。
--     lang_data_models に FILE が無い間は、候補が出ない（意図的）。
--   ・enum の group は convModel = 'ENUM'（v_conv が付与する値）。
--   ・error_values（null / empty など）は、値を持つ型全般に対応づけている。
--
-- seedX
--   その Z が要求する x_id（z_x_element のシード。複数なら ',' 区切り。無ければ '-'）。
--   v_z_element と同じ条件（x に存在する行）で数える。
--   AI が Z を選んだあとに、どの X と組み合わせるかの推奨として見せる。
--
-- isGeneratable = 1 の入力のみ。
-- ============================================================

CREATE VIEW IF NOT EXISTS v_axis_z AS
SELECT
    i.inputKey,
    i.inputKind,
    i.targetId,
    i.convModel,
    z.z_id,
    z.z_kind,
    z.category_id,
    z.group_id,
    z.z_name,
    COALESCE(sd.seedX, '-') AS seedX
FROM u_input i
JOIN (
    SELECT 'string_concepts' AS group_id, 'STRING' AS convModel
    UNION ALL
    SELECT 'string_concepts' AS group_id, 'CHAR' AS convModel
    UNION ALL
    SELECT 'special_chars' AS group_id, 'STRING' AS convModel
    UNION ALL
    SELECT 'special_chars' AS group_id, 'CHAR' AS convModel
    UNION ALL
    SELECT 'encoding' AS group_id, 'STRING' AS convModel
    UNION ALL
    SELECT 'encoding' AS group_id, 'CHAR' AS convModel
    UNION ALL
    SELECT 'injection' AS group_id, 'STRING' AS convModel
    UNION ALL
    SELECT 'injection' AS group_id, 'CHAR' AS convModel
    UNION ALL
    SELECT 'fixed_format' AS group_id, 'STRING' AS convModel
    UNION ALL
    SELECT 'numeric_concepts' AS group_id, 'NUMBER' AS convModel
    UNION ALL
    SELECT 'numeric_concepts' AS group_id, 'DECIMAL' AS convModel
    UNION ALL
    SELECT 'datetime' AS group_id, 'DATE' AS convModel
    UNION ALL
    SELECT 'datetime' AS group_id, 'DATETIME' AS convModel
    UNION ALL
    SELECT 'enum' AS group_id, 'ENUM' AS convModel
    UNION ALL
    SELECT 'error_values' AS group_id, 'STRING' AS convModel
    UNION ALL
    SELECT 'error_values' AS group_id, 'CHAR' AS convModel
    UNION ALL
    SELECT 'error_values' AS group_id, 'NUMBER' AS convModel
    UNION ALL
    SELECT 'error_values' AS group_id, 'DECIMAL' AS convModel
    UNION ALL
    SELECT 'error_values' AS group_id, 'DATE' AS convModel
    UNION ALL
    SELECT 'error_values' AS group_id, 'DATETIME' AS convModel
    UNION ALL
    SELECT 'error_values' AS group_id, 'BOOLEAN' AS convModel
    UNION ALL
    SELECT 'filedata_integrity' AS group_id, 'FILE' AS convModel
    UNION ALL
    SELECT 'filename_filedata_integrity' AS group_id, 'FILE' AS convModel
    UNION ALL
    SELECT 'filename_naming_rule' AS group_id, 'FILE' AS convModel
    UNION ALL
    SELECT 'csv_specific' AS group_id, 'FILE' AS convModel
    UNION ALL
    SELECT 'excel_specific' AS group_id, 'FILE' AS convModel
    UNION ALL
    SELECT 'file_security' AS group_id, 'FILE' AS convModel
) m
    ON m.convModel = i.convModel
JOIN (
    SELECT * FROM r_z_fixed
    UNION ALL
    SELECT * FROM r_z_judge
) z
    ON z.group_id = m.group_id
LEFT JOIN (
    SELECT
        d.z_id,
        GROUP_CONCAT(d.x_id) AS seedX
    FROM (
        SELECT DISTINCT
            zx.z_id,
            x.x_id
        FROM zx
        JOIN x
            ON x.x_id = zx.x_id
        WHERE x.branch_id <> 'Nothing'
          AND (
                x.leaf_id <> 'Nothing'
                OR NOT EXISTS (
                    SELECT 1
                    FROM x c
                    WHERE c.root_id = x.root_id
                      AND c.branch_id = x.branch_id
                      AND c.leaf_id <> 'Nothing'
                )
          )
    ) d
    GROUP BY d.z_id
) sd
    ON sd.z_id = z.z_id
WHERE i.isGeneratable = 1
;
