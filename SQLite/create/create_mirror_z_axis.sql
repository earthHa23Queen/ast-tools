-- ============================================================
-- no.15 create_mirror_z_axis
--
-- 鏡の原理 Z軸カタログ（V2）。
--
-- V2での変更点
--   ・filetype カテゴリの追加（ファイルデータ・ファイル名・CSV・Excel・セキュリティ）
--   ・z_kind の追加
--
-- z_kind は、適用可否の判断と要素の供給をどちらが担うかを表す。
--   確定型     … 正常領域が明示的に定まり、その外側が一意に決まる。
--                 適用可否・要素ともに決定論で扱う。
--   確定型文脈 … 適用可否のみAIが判断し、要素は決定論で供給する。
--                 （CSV特化・Excel特化など、対象がその形式であるかの判断が要るもの）
--   判断型     … 正常領域が閉じておらず、取捨選択にAIの判断が要る。
--                 （Injection系、email・電話番号などの業務固有形式）
--
-- 確定型が要求するX軸の要素は、z_x_element で対応づける。
-- ============================================================

CREATE TABLE IF NOT EXISTS mirror_z_axis (
    n            INTEGER PRIMARY KEY,
    category_id  TEXT,   -- primitives / structured / technical / filetype
    group_id     TEXT,
    z_type       TEXT,
    z_name       TEXT,
    z_id         TEXT,   -- 観点のID。Nothing は見出し行
    z_kind       TEXT,   -- 確定型 / 確定型文脈 / 判断型
    variants     TEXT
);
