package com.ast_tool.junit.common.generator;

import com.ast_tool.junit.common.model.GeneratedValue;
import com.ast_tool.junit.common.model.TestDataInstruction;

import java.util.HashMap;
import java.util.Map;
import java.util.Set;

/**
 * Mirror X: the kind of characters (or the notation) of the value.
 *
 * <p>Seeds cover every x_id of mirror_x_axis.csv except the filedata_root subtree
 * (encoding / extension), which is applied when a FILE value is generated.
 * <ul>
 *   <li>Symbol leaves: the single character written at the end of x_name.</li>
 *   <li>Other leaves: fixed deterministic seeds (hw_hiragana uses the half-width katakana seed,
 *       because half-width hiragana does not exist; the catalog entry is to be revised).</li>
 *   <li>Root / branch nodes: the first code point of each descendant leaf, in catalog order (n).</li>
 * </ul>
 * The table is generated from the catalog. When the catalog changes, regenerate it.
 */
public final class MirrorXValueGenerator {

    /** x_id of the filedata_root subtree. Their value is a file attribute, not a string. */
    public static final Set<String> FILEDATA_IDS = Set.of(
            "filedata_root", "file_encoding", "encoding_utf", "encoding_utf_8",
            "encoding_utf8_bom", "encoding_utf16", "encoding_japan", "encoding_shift_jis",
            "encoding_cp932", "file_extension", "extension_text", "extension_markdown",
            "extension_plain_text", "extension_csv", "extension_programing", "extension_java",
            "extension_typescript", "extension_javascript", "extension_python", "extension_go",
            "extension_cplusplus", "extension_cplusplus_source", "extension_cplusplus_header", "extension_csharp",
            "extension_c", "extension_c_source", "extension_c_header", "extension_rust",
            "extension_php", "extension_css", "extension_html", "extension_html_normal",
            "extension_html_old", "extension_ruby", "extension_sql", "extension_shellscript",
            "extension_powershellscript", "extension_ms_dos_script", "extension_yaml", "extension_yaml_normal",
            "extension_yaml_othername", "extension_office", "extension_office_word", "extension_office_word_normal",
            "extension_office_word_macro", "extension_office_word_old", "extension_office_excel", "extension_office_excel_normal",
            "extension_office_excel_macro", "extension_office_excel_old", "extension_office_powerpoint", "extension_office_powerpoint_normal",
            "extension_office_powerpoint_macro", "extension_office_powerpoint_old", "extension_image", "extension_png",
            "extension_jpeg", "extension_jpeg_othername", "extension_jpeg_normal", "extension_gif",
            "extension_svg", "extension_movie", "extension_mp4", "extension_mov",
            "extension_avi", "extension_webm", "extension_wmv", "extension_voice",
            "extension_wav", "extension_aiff", "extension_mp3", "extension_aac",
            "extension_m4a", "extension_adts", "extension_flac"
    );

    private static final Map<String, String> SEEDS = seeds();

    public GeneratedValue generate(TestDataInstruction instruction, String mirrorId) {
        return GeneratedValue.value(seed(mirrorId));
    }

    /** Returns the seed for the X ID (a "n:" prefix is allowed). */
    public String seed(String mirrorId) {
        String id = MirrorId.parse(mirrorId).symbolicId();
        String seed = SEEDS.get(id);
        if (seed != null) {
            return seed;
        }
        if (FILEDATA_IDS.contains(id)) {
            throw new IllegalStateException(
                    "Mirror X " + id + " is a file attribute and is applied when a FILE value is generated"
            );
        }
        throw new IllegalStateException("Unsupported Mirror X ID: " + mirrorId);
    }

    private static Map<String, String> seeds() {
        Map<String, String> seeds = new HashMap<>();
        seeds.put("string_root", "２２２Ａ１アあ！”“＃＄％＆’（）ー＝＾～｜＠‘「｛；＋：＊」｝，、＜．。＞／・？￥＼＿日髙１１１１１ＴＦ①☺　𠮷222A1ｱｱ!\"#$%&'()-=^~|@`[{;+:*]},<.>/?\\_11111\t\r\nTF ,\t /#~|;\r\n\\&%`'\"");
        seeds.put("full_width", "２２２Ａ１アあ！”“＃＄％＆’（）ー＝＾～｜＠‘「｛；＋：＊」｝，、＜．。＞／・？￥＼＿日髙１１１１１ＴＦ①☺　𠮷");
        seeds.put("fw_date_time", "２２２");
        seeds.put("fw_date", "２０００－０１－０１");
        seeds.put("fw_datetime", "２０００－０１－０１Ｔ００：００：００");
        seeds.put("fw_datetime_tz", "２０００－０１－０１Ｔ００：００：００＋０９：００");
        seeds.put("fw_text", "Ａ１アあ！”“＃＄％＆’（）ー＝＾～｜＠‘「｛；＋：＊」｝，、＜．。＞／・？￥＼＿日髙");
        seeds.put("fw_alphanum", "Ａ１");
        seeds.put("fw_alpha", "ＡｂＣ");
        seeds.put("fw_numeric_char", "１２３");
        seeds.put("fw_kana", "アあ");
        seeds.put("fw_katakana", "アイウ");
        seeds.put("fw_hiragana", "あいう");
        seeds.put("fw_symbol", "！”“＃＄％＆’（）ー＝＾～｜＠‘「｛；＋：＊」｝，、＜．。＞／・？￥＼＿");
        seeds.put("fw_exclamation_mark", "！");
        seeds.put("fw_double_quotation_mark_1", "”");
        seeds.put("fw_double_quotation_mark_2", "“");
        seeds.put("fw_number_sign", "＃");
        seeds.put("fw_dollar_sign", "＄");
        seeds.put("fw_percent_sign", "％");
        seeds.put("fw_ampersand", "＆");
        seeds.put("fw_single_quotation_mark", "’");
        seeds.put("fw_left_parenthesis", "（");
        seeds.put("fw_right_parenthesis", "）");
        seeds.put("fw_hyphen", "ー");
        seeds.put("fw_equals_sign", "＝");
        seeds.put("fw_caret", "＾");
        seeds.put("fw_tilde", "～");
        seeds.put("fw_vertical_bar", "｜");
        seeds.put("fw_at_sign", "＠");
        seeds.put("fw_backtick", "‘");
        seeds.put("fw_left_square_bracket", "「");
        seeds.put("fw_left_curly_brace", "｛");
        seeds.put("fw_semicolon", "；");
        seeds.put("fw_plus_sign", "＋");
        seeds.put("fw_colon", "：");
        seeds.put("fw_asterisk", "＊");
        seeds.put("fw_right_square_bracket", "」");
        seeds.put("fw_right_curly_brace", "｝");
        seeds.put("fw_comma", "，");
        seeds.put("fw_japanese_comma", "、");
        seeds.put("fw_left_angle_bracket", "＜");
        seeds.put("fw_period", "．");
        seeds.put("fw_japanese_period", "。");
        seeds.put("fw_right_angle_bracket", "＞");
        seeds.put("fw_slash", "／");
        seeds.put("fw_interpunct", "・");
        seeds.put("fw_question_mark", "？");
        seeds.put("fw_yen_sign", "￥");
        seeds.put("fw_backslash", "＼");
        seeds.put("fw_underscore", "＿");
        seeds.put("fw_kanji", "日髙");
        seeds.put("fw_kanji_common", "日本語");
        seeds.put("fw_kanji_variant", "髙");
        seeds.put("fw_numeric_value", "１１１１１");
        seeds.put("fw_decimal_system", "１１");
        seeds.put("fw_integer", "１２３");
        seeds.put("fw_float", "１．５");
        seeds.put("fw_binary", "１０１");
        seeds.put("fw_octal", "１７");
        seeds.put("fw_hex", "１Ｆ");
        seeds.put("fw_special", "ＴＦ①☺　𠮷");
        seeds.put("fw_bool", "ＴＦ");
        seeds.put("fw_bool_true", "ＴＲＵＥ");
        seeds.put("fw_bool_false", "ＦＡＬＳＥ");
        seeds.put("fw_env_dependent", "①");
        seeds.put("fw_emoji", "☺");
        seeds.put("fw_space", "　");
        seeds.put("fw_surrogate", "𠮷");
        seeds.put("half_width", "222A1ｱｱ!\"#$%&'()-=^~|@`[{;+:*]},<.>/?\\_11111\t\r\nTF ,\t /#~|;\r\n\\&%`'\"");
        seeds.put("hw_date_time", "222");
        seeds.put("hw_date", "2000-01-01");
        seeds.put("hw_datetime", "2000-01-01T00:00:00");
        seeds.put("hw_datetime_tz", "2000-01-01T00:00:00+09:00");
        seeds.put("hw_text", "A1ｱｱ!\"#$%&'()-=^~|@`[{;+:*]},<.>/?\\_");
        seeds.put("hw_alphanum", "A1");
        seeds.put("hw_alpha", "AbC");
        seeds.put("hw_numeric_char", "123");
        seeds.put("hw_kana", "ｱｱ");
        seeds.put("hw_katakana", "ｱｲｳ");
        seeds.put("hw_hiragana", "ｱｲｳ");
        seeds.put("hw_symbol", "!\"#$%&'()-=^~|@`[{;+:*]},<.>/?\\_");
        seeds.put("hw_exclamation_mark", "!");
        seeds.put("hw_double_quotation_mark", "\"");
        seeds.put("hw_number_sign", "#");
        seeds.put("hw_dollar_sign", "$");
        seeds.put("hw_percent_sign", "%");
        seeds.put("hw_ampersand", "&");
        seeds.put("hw_single_quotation_mark", "'");
        seeds.put("hw_left_parenthesis", "(");
        seeds.put("hw_right_parenthesis", ")");
        seeds.put("hw_hyphen", "-");
        seeds.put("hw_equals_sign", "=");
        seeds.put("hw_caret", "^");
        seeds.put("hw_tilde", "~");
        seeds.put("hw_vertical_bar", "|");
        seeds.put("hw_at_sign", "@");
        seeds.put("hw_backtick", "`");
        seeds.put("hw_left_square_bracket", "[");
        seeds.put("hw_left_curly_brace", "{");
        seeds.put("hw_semicolon", ";");
        seeds.put("hw_plus_sign", "+");
        seeds.put("hw_colon", ":");
        seeds.put("hw_asterisk", "*");
        seeds.put("hw_right_square_bracket", "]");
        seeds.put("hw_right_curly_brace", "}");
        seeds.put("hw_comma", ",");
        seeds.put("hw_left_angle_bracket", "<");
        seeds.put("hw_period", ".");
        seeds.put("hw_right_angle_bracket", ">");
        seeds.put("hw_slash", "/");
        seeds.put("hw_question_mark", "?");
        seeds.put("hw_backslash", "\\");
        seeds.put("hw_underscore", "_");
        seeds.put("hw_numeric_value", "11111");
        seeds.put("hw_decimal_system", "11");
        seeds.put("hw_integer", "123");
        seeds.put("hw_float", "1.5");
        seeds.put("hw_binary", "101");
        seeds.put("hw_octal", "17");
        seeds.put("hw_hex", "1F");
        seeds.put("hw_special", "\t\r\nTF ,\t /#~|;\r\n\\&%`'\"");
        seeds.put("hw_special_tab", "\t");
        seeds.put("hw_special_crlf", "\r\n");
        seeds.put("hw_special_lf", "\n");
        seeds.put("hw_bool", "TF");
        seeds.put("hw_bool_true", "TRUE");
        seeds.put("hw_bool_false", "FALSE");
        seeds.put("hw_space", " ");
        seeds.put("hw_delimiter", ",\t /#~|;\r\n");
        seeds.put("hw_delimiter_comma", ",");
        seeds.put("hw_delimiter_tab", "\t");
        seeds.put("hw_delimiter_space", " ");
        seeds.put("hw_delimiter_slash", "/");
        seeds.put("hw_delimiter_number_sign", "#");
        seeds.put("hw_delimiter_tilde", "~");
        seeds.put("hw_delimiter_vertical_bar", "|");
        seeds.put("hw_delimiter_semicolon", ";");
        seeds.put("hw_delimiter_crlf", "\r\n");
        seeds.put("hw_delimiter_lf", "\n");
        seeds.put("hw_escape", "\\&%`'\"");
        seeds.put("hw_escape_backslash", "\\");
        seeds.put("hw_escape_ampersand", "&");
        seeds.put("hw_escape_percent_sign", "%");
        seeds.put("hw_escape_backtick", "`");
        seeds.put("hw_escape_multiple_times_single_quotation_mark", "''");
        seeds.put("hw_escape_multiple_times_double_quotation_mark", "\"\"");
        seeds.put("numeric_root", "11111");
        seeds.put("numeric_decimal_system", "11");
        seeds.put("numeric_integer", "123");
        seeds.put("numeric_decimal", "1.5");
        seeds.put("numeric_n_system", "111");
        seeds.put("numeric_binary", "101");
        seeds.put("numeric_octal", "17");
        seeds.put("numeric_hex", "1F");
        seeds.put("datetime_root", "2202+9");
        seeds.put("datetime_value", "2000-01-01T00:00:00");
        seeds.put("date_value", "2000-01-01");
        seeds.put("time_value", "00:00:00");
        seeds.put("datetime_zone_value", "2000-01-01T00:00:00+09:00");
        seeds.put("time_zone_value", "+09:00");
        seeds.put("unix_timestamp", "946684800");
        return Map.copyOf(seeds);
    }
}
