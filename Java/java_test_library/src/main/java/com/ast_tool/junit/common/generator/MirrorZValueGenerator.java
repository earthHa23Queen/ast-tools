package com.ast_tool.junit.common.generator;

import com.ast_tool.junit.common.model.GeneratedValue;
import com.ast_tool.junit.common.model.TestDataInstruction;
import com.ast_tool.junit.common.model.UnrepresentableReason;
import com.ast_tool.junit.common.model.UnrepresentableValueException;

import java.math.BigDecimal;
import java.util.Map;
import java.util.Set;
import java.util.stream.Collectors;
import java.util.stream.Stream;

/**
 * Mirror Z: the meaning, format or pattern of the value.
 *
 * <p>Covers every z_id of mirror_z_axis.csv except the filetype category ({@link #FILE_TYPE_IDS}),
 * which is applied when a FILE value is generated. The filetype IDs are listed by name, not by prefix,
 * because other categories share the prefixes (e.g. excel_serial__* is a datetime serial value).
 *
 * <p>Z with a variable part has a template. "{x}" is replaced by the default character,
 * or by the Mirror X seed when X is combined (see MirrorCombinations).
 */
public final class MirrorZValueGenerator {

    /** z_id of the csv_specific subcategory. */
    public static final Set<String> CSV_IDS = Set.of(
            "csv_header", "csv_header_nothing", "csv_delimiter", "csv_quote",
            "csv_field_include_line_break", "csv_field_include_comma", "csv_field_include_quote",
            "csv_column_count", "csv_trailing_newline", "csv_trailing_newline_nothing"
    );

    /** z_id of the excel_specific subcategory. */
    public static final Set<String> EXCEL_IDS = Set.of(
            "excel_multiple_sheets", "excel_empty_sheets", "excel_merged_cells", "excel_formula_cells",
            "excel_date_cells", "excel_hidden_sheets", "excel_password-protected_files"
    );

    /** z_id of the filetype category (except Nothing). */
    public static final Set<String> FILE_TYPE_IDS = Stream.of(
            Set.of(
                    "filedata_letters_only", "filedata_numbers_only", "filedata_symbols_only",
                    "filedata_mixed_half-width_and_full-width", "filedata_alphanumeric_mix", "filedata_chaotic_mix"
            ),
            Set.of("file_extension_spoofing", "file_corrupted_data", "file_interrupted_data"),
            Set.of(
                    "filename_letters_only", "filename_numbers_only", "filename_symbols_only",
                    "filename_mixed_half-width_and_full-width", "filename_alphanumeric_mix",
                    "filename_char_type_chaotic_mix", "filename_reserved_device_name",
                    "filename_leading_half-width_space", "filename_leading_full-width_space",
                    "filename_leading_half-width_period", "filename_leading_full-width_period",
                    "filename_path_string", "filename_double_extension", "filename_no_extension",
                    "filename_uppercase_extension", "filename_unicode_normalization_difference_nfc",
                    "filename_unicode_normalization_difference_nfd", "filename_string_chaotic_mix"
            ),
            CSV_IDS,
            EXCEL_IDS,
            Set.of(
                    "file_security_embedded_eicar_test_string", "file_security_file_with_macros",
                    "file_security_zip_bomb", "file_security_pixel_bomb", "file_security_multiple_chaotic_mix"
            )
    ).flatMap(Set::stream).collect(Collectors.toUnmodifiableSet());

    private static final String X = "{x}";

    /** Templates and their default for "{x}". */
    private static final Map<String, String[]> TEMPLATES = Map.of(
            "half-width@", new String[]{"user{x}example.com", "@"},
            "full-width@", new String[]{"user{x}example.com", "＠"},
            "phone_with_hyphen", new String[]{"03{x}1234{x}5678", "-"},
            "postal_with_hyphen", new String[]{"123{x}4567", "-"},
            "space", new String[]{"{x}", " "},
            "surrogate_pair", new String[]{"{x}", "😀"},
            "environment-dependent_character", new String[]{"{x}", "①"},
            "sql", new String[]{"{x} OR {x}1{x}={x}1", "'"},
            "os_command", new String[]{"echo mirror_test{x}", ""},
            "html/script", new String[]{"<script>alert({x}1{x})</script>", ""}
    );

    private final NormalValueGenerator normal = new NormalValueGenerator();

    public GeneratedValue generate(TestDataInstruction instruction, String mirrorId) {
        String id = MirrorId.parse(mirrorId).symbolicId();

        String[] template = TEMPLATES.get(id);
        if (template != null) {
            return GeneratedValue.value(template[0].replace(X, template[1]));
        }

        return switch (id) {
            case "half-width_only" -> GeneratedValue.value("ABC123");
            case "full-width_only" -> GeneratedValue.value("ＡＢＣ１２３");
            case "letters_only" -> GeneratedValue.value("AbCd");
            case "numbers_only" -> GeneratedValue.value("1234");
            case "symbols_only" -> GeneratedValue.value("!@#$");
            case "mixed_half-width_and_full-width" -> GeneratedValue.value("AＢ1２");
            case "alphanumeric_mix" -> GeneratedValue.value("Ab12");
            case "chaotic_mix" -> GeneratedValue.value("AＢ1２!＠漢");

            case "integer_positive" -> GeneratedValue.value("1");
            case "integer_negative" -> GeneratedValue.value("-1");
            case "integer_zero" -> GeneratedValue.value("0");
            case "decimal_positive" -> GeneratedValue.value("1.5");
            case "decimal_negative" -> GeneratedValue.value("-1.5");
            case "decimal_repeating" -> GeneratedValue.value("0.3333333333333333");

            case "zero-padding_enabled" -> GeneratedValue.value("0001");
            case "zero-padding_disabled" -> GeneratedValue.value("1");
            case "sign_indication_plus_sign_included" -> GeneratedValue.value("+1");
            case "sign_indication_minus_sign_included" -> GeneratedValue.value("-1");
            case "exponential_notation" -> GeneratedValue.value("1E3");
            case "comma-separated" -> GeneratedValue.value("1,000");

            case "valid_value", "within_valid_range" -> normal.generate(instruction);
            case "invalid_value" -> GeneratedValue.value("__INVALID__");
            case "out_of_range" -> outOfRange(instruction);
            case "leap_year" -> GeneratedValue.value("2000-02-29");
            case "zero_padded" -> GeneratedValue.value("2000-01-01T01:02:03");
            case "not_zero_padded" -> GeneratedValue.value("2000-1-1T1:2:3");
            case "with_time_zone" -> GeneratedValue.value("2000-01-01T00:00:00+09:00");
            case "without_time_zone" -> GeneratedValue.value("2000-01-01T00:00:00");

            case "unix_timestamp__seconds" -> GeneratedValue.value("946684800");
            case "unix_timestamp__milliseconds" -> GeneratedValue.value("946684800000");
            case "unix_timestamp__negative" -> GeneratedValue.value("-1");
            case "unix_timestamp__32_bit_boundary" -> GeneratedValue.value("2147483647");

            case "excel_serial__integer" -> GeneratedValue.value("36526");
            case "excel_serial__decimal" -> GeneratedValue.value("36526.5");
            case "excel_serial__negative" -> GeneratedValue.value("-1");
            case "excel_serial__feb_29_1900_bug" -> GeneratedValue.value("60");

            case "invalid_domain" -> GeneratedValue.value("user@invalid_domain");
            case "phone_without_hyphen" -> GeneratedValue.value("0312345678");
            case "postal_without_hyphen" -> GeneratedValue.value("1234567");
            case "insufficient_length" -> GeneratedValue.value("1");
            case "within_definition" -> enumWithin(instruction);
            case "outside_the_definition" -> GeneratedValue.value("__OUTSIDE_DEFINITION__");

            case "control_character_null" -> GeneratedValue.value("\u0000");
            case "character_with_mapping_differences" -> GeneratedValue.value("髙");

            case "mathematical_formula" -> GeneratedValue.value("=1+1");

            case "db_null", "null" -> GeneratedValue.nullValue();
            case "empty" -> GeneratedValue.emptyValue();
            case "undefined" -> GeneratedValue.value("__UNDEFINED__");

            default -> {
                if (isFileType(id)) {
                    throw new IllegalStateException(
                            "Mirror Z " + id + " is a file pattern and is applied when a FILE value is generated"
                    );
                }
                throw new IllegalStateException("Unsupported Mirror Z ID: " + mirrorId);
            }
        };
    }

    /** X + Z: the template with the X seed in the variable part. */
    public String withX(String mirrorId, String xSeed) {
        String id = MirrorId.parse(mirrorId).symbolicId();
        String[] template = TEMPLATES.get(id);
        if (template == null) {
            throw new IllegalStateException("Mirror Z " + id + " has no variable part for Mirror X");
        }
        return template[0].replace(X, xSeed);
    }

    static boolean hasTemplate(String id) {
        return TEMPLATES.containsKey(id);
    }

    static boolean isFileType(String id) {
        return FILE_TYPE_IDS.contains(id);
    }

    private GeneratedValue enumWithin(TestDataInstruction instruction) {
        if (instruction.referenceValues().isEmpty()) {
            throw new IllegalStateException(
                    "within_definition requires referenceValues: " + instruction.key()
            );
        }
        return GeneratedValue.value(instruction.referenceValues().get(0));
    }

    private GeneratedValue outOfRange(TestDataInstruction instruction) {
        String max = instruction.validationMax();
        if (isDefined(max) && !"-1".equals(max.trim())) {
            return GeneratedValue.value(
                    new BigDecimal(max.trim()).add(BigDecimal.ONE).stripTrailingZeros().toPlainString()
            );
        }
        String min = instruction.validationMin();
        if (isDefined(min) && !"-1".equals(min.trim())) {
            return GeneratedValue.value(
                    new BigDecimal(min.trim()).subtract(BigDecimal.ONE).stripTrailingZeros().toPlainString()
            );
        }
        throw new UnrepresentableValueException(
                UnrepresentableReason.BOUNDARY_UNDEFINED,
                "out_of_range requires validationMin or validationMax: " + instruction.key()
        );
    }

    private static boolean isDefined(String value) {
        return value != null && !value.isBlank() && !"-".equals(value.trim());
    }
}
