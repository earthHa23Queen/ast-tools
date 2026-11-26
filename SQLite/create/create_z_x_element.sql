-- ============================================================
-- no.23 create_z_x_element
--
-- Z軸の観点が要求する、X軸の要素（x_id）の対応表。1つのz_idに対し複数のx_idを持てる（1対多）。
--
-- 例
--   csv_field_include_comma      → (カンマの x_id)
--   csv_field_include_quote      → (ダブルクォートの x_id)
--   csv_field_include_line_break → (改行の x_id)
--
-- 供給のタイミングは z_kind によって異なるが、表の構造は同じ。
--   確定型・確定型文脈 … 観点が適用されると決まった時点で、決定論的に供給する
--   判断型             … AIが適用を選んだ場合にのみ供給する
--
-- この表があることで、「Zが何を確認するか」を決めた後に
-- 「そのために何の文字を入れるか」をAIに選ばせずに済む。
-- ============================================================

CREATE TABLE IF NOT EXISTS z_x_element (
    n                INTEGER PRIMARY KEY,
    z_id             TEXT,  -- mirror_z_axis.z_id
    x_id             TEXT,  -- mirror_x_axis.x_id（1つのz_idに対して複数行：1対多）
    memo             TEXT
);
