package com.ast_tool.junit.common.file;

import com.ast_tool.junit.common.generator.MirrorId;
import com.ast_tool.junit.common.generator.MirrorZValueGenerator;
import com.ast_tool.junit.common.model.FileBlockedException;
import com.ast_tool.junit.common.model.TestDataInstruction;

import javax.imageio.ImageIO;
import java.awt.image.BufferedImage;
import java.io.ByteArrayOutputStream;
import java.io.IOException;
import java.nio.ByteBuffer;
import java.nio.ByteOrder;
import java.nio.charset.Charset;
import java.text.Normalizer;
import java.util.HashMap;
import java.util.Map;

/**
 * Builds the bytes of a FILE value from its Mirror axes.
 *
 * <ul>
 *   <li>X (filedata): the extension (file_extension_*) sets the suffix and category;
 *       the encoding (file_encoding_*) sets the charset.</li>
 *   <li>Y: filename_length_* sets the file-name length (filename_null → the whole value is null);
 *       filevolume_* sets the byte size of text / binary content.</li>
 *   <li>Z: csv_* / excel_* shape the content; filename_* shape the name;
 *       filedata_* shape the character set of the text data; the mismatch patterns corrupt or spoof;
 *       file_security_* are gated by the SafetyValve.</li>
 * </ul>
 * Everything is deterministic. The security-sensitive patterns throw {@link FileBlockedException}
 * unless the safety valve permits them (and even then only a benign placeholder is written for now).
 */
public final class FileValueGenerator {

    enum Category {
        TEXT, XMLTEXT, CSVTEXT, IMAGE_PNG, IMAGE_GIF, IMAGE_JPEG, AUDIO_WAV, AUDIO_AIFF, BIN,
        OFFICE_WORD, OFFICE_EXCEL, OFFICE_PPT
    }

    record Ext(String suffix, Category category) {
    }

    record Enc(String charset, boolean bom) {
    }

    private static final Map<String, Ext> EXT = extensions();
    private static final Map<String, Enc> ENC = encodings();
    private static final String DEFAULT_BASE = "testfile";

    private final SafetyValve safetyValve;

    public FileValueGenerator(SafetyValve safetyValve) {
        this.safetyValve = safetyValve;
    }

    /** True for a value_length Mirror Y (filename_null means the whole file value is null). */
    public boolean isNull(TestDataInstruction instruction) {
        return "filename_null".equals(id(instruction.mirrorY()));
    }

    public FilePlan plan(TestDataInstruction instruction) {
        String xId = id(instruction.mirrorX());
        String yId = id(instruction.mirrorY());
        String zId = id(instruction.mirrorZ());

        if (zId != null && SafetyValve.isDangerous(zId)) {
            if (!safetyValve.isAllowed()) {
                throw new FileBlockedException(safetyValve.blockedDetail(zId));
            }
        }

        String min = instruction.validationMin();
        String max = instruction.validationMax();

        Ext ext = resolveExt(xId, zId);
        Enc enc = resolveEnc(xId);
        String fileName = resolveFileName(ext, yId, zId, min, max);

        byte[] content = buildContent(ext, enc, zId, yId, min, max);
        return new FilePlan(fileName, content, contentType(ext.suffix()));
    }

    // ------------------------------------------------------------------
    // extension / charset / file name
    // ------------------------------------------------------------------

    private Ext resolveExt(String xId, String zId) {
        if (zId != null) {
            if (isCsvZ(zId)) {
                return new Ext(".csv", Category.CSVTEXT);
            }
            if (isExcelZ(zId)) {
                return new Ext(".xlsx", Category.OFFICE_EXCEL);
            }
        }
        if (xId != null && EXT.containsKey(xId)) {
            return EXT.get(xId);
        }
        if (xId != null && !ENC.containsKey(xId)) {
            throw new IllegalStateException("Unsupported file Mirror X ID: " + xId);
        }
        return new Ext(".txt", Category.TEXT);
    }

    private Enc resolveEnc(String xId) {
        if (xId != null && ENC.containsKey(xId)) {
            return ENC.get(xId);
        }
        return new Enc("UTF-8", false);
    }

    private String resolveFileName(Ext ext, String yId, String zId, String min, String max) {
        String suffix = ext.suffix();
        String base = DEFAULT_BASE;

        if (yId != null && yId.startsWith("filename")) {
            base = switch (yId) {
                case "filename_null" -> base; // handled as a null value by the runtime
                case "filename_empty" -> "";
                case "filename_length_min" -> repeat("a", requireInt(min, 1));
                case "filename_length_min_minus_1" -> repeat("a", Math.max(0, requireInt(min, 1) - 1));
                case "filename_length_max" -> repeat("a", requireInt(max, 8));
                case "filename_length_max_plus_1" -> repeat("a", requireInt(max, 8) + 1);
                case "filename_length_normal_mid" -> DEFAULT_BASE;
                default -> DEFAULT_BASE;
            };
        }

        if (zId != null && (zId.startsWith("filename_") || zId.startsWith("file_"))) {
            switch (zId) {
                case "filename_letters_only" -> base = "abcABC";
                case "filename_numbers_only" -> base = "123456";
                case "filename_symbols_only" -> base = "_-+()";
                case "filename_mixed_half-width_and_full-width" -> base = "aｂＣ";
                case "filename_alphanumeric_mix" -> base = "abc123";
                case "filename_char_type_chaotic_mix", "filename_string_chaotic_mix" -> base = "aＢ1_漢";
                case "filename_reserved_device_name" -> {
                    return "CON";
                }
                case "filename_leading_half-width_space" -> base = " " + DEFAULT_BASE;
                case "filename_leading_full-width_space" -> base = "　" + DEFAULT_BASE;
                case "filename_leading_half-width_period" -> base = "." + DEFAULT_BASE;
                case "filename_leading_full-width_period" -> base = "．" + DEFAULT_BASE;
                case "filename_path_string" -> base = "dir/sub/" + DEFAULT_BASE;
                case "filename_double_extension" -> base = DEFAULT_BASE + ".txt";
                case "filename_no_extension" -> {
                    return base;
                }
                case "filename_uppercase_extension" -> suffix = suffix.toUpperCase();
                case "filename_unicode_normalization_difference_nfc" ->
                        base = Normalizer.normalize("café", Normalizer.Form.NFC);
                case "filename_unicode_normalization_difference_nfd" ->
                        base = Normalizer.normalize("café", Normalizer.Form.NFD);
                default -> {
                    // not a file-name rule (e.g. file_corrupted_data); the name stays default
                }
            }
        }
        return base + suffix;
    }

    // ------------------------------------------------------------------
    // content
    // ------------------------------------------------------------------

    private byte[] buildContent(Ext ext, Enc enc, String zId, String yId, String min, String max) {
        if (zId != null && SafetyValve.isDangerous(zId)) {
            // Permitted by the safety valve: a benign placeholder for now (real payloads are a later step).
            return text("mirror_security_placeholder", enc);
        }

        byte[] content = switch (ext.category()) {
            case CSVTEXT -> text(csv(zId), enc);
            case TEXT, XMLTEXT -> text(textData(zId), enc);
            case IMAGE_PNG -> image("png");
            case IMAGE_GIF -> image("gif");
            case IMAGE_JPEG -> image("jpg");
            case AUDIO_WAV -> wav();
            case AUDIO_AIFF -> aiff();
            case BIN -> signature(ext.suffix());
            case OFFICE_WORD -> OfficeFiles.word(ext.suffix());
            case OFFICE_EXCEL -> OfficeFiles.excel(zId, ext.suffix());
            case OFFICE_PPT -> OfficeFiles.powerpoint(ext.suffix());
        };

        if (zId != null) {
            content = switch (zId) {
                case "file_extension_spoofing" -> text("this is text, not " + ext.suffix(), enc);
                case "file_corrupted_data" -> corrupt(content);
                case "file_interrupted_data" -> interrupt(content);
                default -> content;
            };
        }

        return applyVolume(content, ext.category(), yId, min, max);
    }

    private static String textData(String zId) {
        if (zId == null) {
            return "mirror_test";
        }
        return switch (zId) {
            case "filedata_letters_only" -> "abcABC";
            case "filedata_numbers_only" -> "123456";
            case "filedata_symbols_only" -> "!@#$%";
            case "filedata_mixed_half-width_and_full-width" -> "Aａ1１";
            case "filedata_alphanumeric_mix" -> "Ab12";
            case "filedata_chaotic_mix" -> "Aａ1!漢";
            default -> "mirror_test";
        };
    }

    private static String csv(String zId) {
        if (zId == null) {
            return "col1,col2\nval1,val2\n";
        }
        return switch (zId) {
            case "csv_header" -> "col1,col2\nval1,val2\n";
            case "csv_header_nothing" -> "val1,val2\nval3,val4\n";
            case "csv_delimiter" -> "col1\tcol2\nval1\tval2\n";
            case "csv_quote" -> "\"col1\",\"col2\"\n\"val1\",\"val2\"\n";
            case "csv_field_include_line_break" -> "col1,col2\n\"line1\nline2\",val2\n";
            case "csv_field_include_comma" -> "col1,col2\n\"a,b\",val2\n";
            case "csv_field_include_quote" -> "col1,col2\n\"a\"\"b\",val2\n";
            case "csv_column_count" -> "col1,col2\nval1,val2,val3\n";
            case "csv_trailing_newline" -> "col1,col2\nval1,val2\n";
            case "csv_trailing_newline_nothing" -> "col1,col2\nval1,val2";
            default -> "col1,col2\nval1,val2\n";
        };
    }

    private static byte[] text(String value, Enc enc) {
        Charset charset = Charset.forName(enc.charset());
        byte[] body = value.getBytes(charset);
        if (enc.bom() && "UTF-8".equalsIgnoreCase(enc.charset())) {
            byte[] withBom = new byte[body.length + 3];
            withBom[0] = (byte) 0xEF;
            withBom[1] = (byte) 0xBB;
            withBom[2] = (byte) 0xBF;
            System.arraycopy(body, 0, withBom, 3, body.length);
            return withBom;
        }
        return body;
    }

    private static byte[] image(String format) {
        try (ByteArrayOutputStream out = new ByteArrayOutputStream()) {
            BufferedImage image = new BufferedImage(1, 1, BufferedImage.TYPE_INT_RGB);
            if (!ImageIO.write(image, format, out)) {
                throw new IllegalStateException("No ImageIO writer for " + format);
            }
            return out.toByteArray();
        } catch (IOException e) {
            throw new IllegalStateException("Failed to create " + format + " image", e);
        }
    }

    private static byte[] wav() {
        int sampleRate = 8000;
        int dataLen = 0;
        ByteBuffer buffer = ByteBuffer.allocate(44).order(ByteOrder.LITTLE_ENDIAN);
        buffer.put("RIFF".getBytes(Charset.forName("US-ASCII")));
        buffer.putInt(36 + dataLen);
        buffer.put("WAVE".getBytes(Charset.forName("US-ASCII")));
        buffer.put("fmt ".getBytes(Charset.forName("US-ASCII")));
        buffer.putInt(16);
        buffer.putShort((short) 1);
        buffer.putShort((short) 1);
        buffer.putInt(sampleRate);
        buffer.putInt(sampleRate * 2);
        buffer.putShort((short) 2);
        buffer.putShort((short) 16);
        buffer.put("data".getBytes(Charset.forName("US-ASCII")));
        buffer.putInt(dataLen);
        return buffer.array();
    }

    private static byte[] aiff() {
        ByteBuffer buffer = ByteBuffer.allocate(54).order(ByteOrder.BIG_ENDIAN);
        buffer.put("FORM".getBytes(Charset.forName("US-ASCII")));
        buffer.putInt(46);
        buffer.put("AIFF".getBytes(Charset.forName("US-ASCII")));
        buffer.put("COMM".getBytes(Charset.forName("US-ASCII")));
        buffer.putInt(18);
        buffer.putShort((short) 1);   // channels
        buffer.putInt(0);             // sample frames
        buffer.putShort((short) 16);  // sample size
        buffer.put(new byte[10]);     // 80-bit sample rate (zeroed)
        buffer.put("SSND".getBytes(Charset.forName("US-ASCII")));
        buffer.putInt(0);
        return buffer.array();
    }

    private static byte[] signature(String suffix) {
        return switch (suffix.toLowerCase()) {
            case ".mp4", ".mov", ".m4a" -> new byte[]{
                    0, 0, 0, 0x18, 'f', 't', 'y', 'p', 'i', 's', 'o', 'm', 0, 0, 0, 0, 'i', 's', 'o', 'm'
            };
            case ".avi" -> concat("RIFF".getBytes(ascii()), new byte[]{0, 0, 0, 0}, "AVI ".getBytes(ascii()));
            case ".webm" -> new byte[]{0x1A, 0x45, (byte) 0xDF, (byte) 0xA3};
            case ".wmv" -> new byte[]{
                    0x30, 0x26, (byte) 0xB2, 0x75, (byte) 0x8E, 0x66, (byte) 0xCF, 0x11,
                    (byte) 0xA6, (byte) 0xD9, 0x00, (byte) 0xAA, 0x00, 0x62, (byte) 0xCE, 0x6C
            };
            case ".mp3" -> new byte[]{'I', 'D', '3', 3, 0, 0, 0, 0, 0, 0};
            case ".aac" -> new byte[]{(byte) 0xFF, (byte) 0xF1, 0x50, (byte) 0x80, 0x01, 0x40, 0x01};
            case ".flac" -> "fLaC".getBytes(ascii());
            default -> "mirror".getBytes(ascii());
        };
    }

    private byte[] applyVolume(byte[] content, Category category, String yId, String min, String max) {
        if (yId == null || !yId.startsWith("filevolume")) {
            return content;
        }
        boolean resizable = category == Category.TEXT || category == Category.XMLTEXT
                || category == Category.CSVTEXT || category == Category.BIN;
        if (!resizable) {
            return content;
        }
        int target = switch (yId) {
            case "filevolume_empty" -> 0;
            case "filevolume_min" -> requireInt(min, 1);
            case "filevolume_min_minus_1" -> Math.max(0, requireInt(min, 1) - 1);
            case "filevolume_max" -> requireInt(max, 1024);
            case "filevolume_max_plus_1" -> requireInt(max, 1024) + 1;
            case "filevolume_normal_mid" -> content.length;
            default -> content.length;
        };
        if (target == content.length) {
            return content;
        }
        byte[] out = new byte[target];
        for (int i = 0; i < target; i++) {
            out[i] = i < content.length ? content[i] : (byte) 'A';
        }
        return out;
    }

    private static byte[] corrupt(byte[] content) {
        byte[] out = content.clone();
        for (int i = Math.min(4, out.length); i < out.length; i++) {
            out[i] = (byte) 0xFF;
        }
        return out;
    }

    private static byte[] interrupt(byte[] content) {
        int half = content.length / 2;
        byte[] out = new byte[half];
        System.arraycopy(content, 0, out, 0, half);
        return out;
    }

    // ------------------------------------------------------------------
    // helpers
    // ------------------------------------------------------------------

    private static int requireInt(String raw, int fallback) {
        if (raw == null || raw.isBlank() || "-".equals(raw.trim()) || "-1".equals(raw.trim())) {
            return fallback;
        }
        try {
            return Integer.parseInt(raw.trim());
        } catch (NumberFormatException e) {
            return fallback;
        }
    }

    private static String contentType(String suffix) {
        return switch (suffix.toLowerCase()) {
            case ".csv" -> "text/csv";
            case ".txt", ".md" -> "text/plain";
            case ".html", ".htm" -> "text/html";
            case ".svg" -> "image/svg+xml";
            case ".png" -> "image/png";
            case ".gif" -> "image/gif";
            case ".jpg", ".jpeg" -> "image/jpeg";
            case ".xlsx", ".xlsm" -> "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet";
            case ".docx", ".docm" -> "application/vnd.openxmlformats-officedocument.wordprocessingml.document";
            default -> "application/octet-stream";
        };
    }

    private static boolean isCsvZ(String zId) {
        return MirrorZValueGenerator.CSV_IDS.contains(zId);
    }

    private static boolean isExcelZ(String zId) {
        return MirrorZValueGenerator.EXCEL_IDS.contains(zId);
    }

    private static Charset ascii() {
        return Charset.forName("US-ASCII");
    }

    private static byte[] concat(byte[]... parts) {
        int len = 0;
        for (byte[] p : parts) {
            len += p.length;
        }
        byte[] out = new byte[len];
        int pos = 0;
        for (byte[] p : parts) {
            System.arraycopy(p, 0, out, pos, p.length);
            pos += p.length;
        }
        return out;
    }

    private static String repeat(String seed, int count) {
        return count <= 0 ? "" : seed.repeat(count);
    }

    private static String id(String value) {
        if (value == null || value.isBlank() || "-".equals(value.trim())) {
            return null;
        }
        return MirrorId.parse(value).symbolicId();
    }

    private static Map<String, Ext> extensions() {
        Map<String, Ext> ext = new HashMap<>();
        ext.put("file_extension", new Ext(".md", Category.TEXT));
        ext.put("extension_text", new Ext(".md", Category.TEXT));
        ext.put("extension_markdown", new Ext(".md", Category.TEXT));
        ext.put("extension_plain_text", new Ext(".txt", Category.TEXT));
        ext.put("extension_csv", new Ext(".csv", Category.CSVTEXT));
        ext.put("extension_programing", new Ext(".java", Category.TEXT));
        ext.put("extension_java", new Ext(".java", Category.TEXT));
        ext.put("extension_typescript", new Ext(".ts", Category.TEXT));
        ext.put("extension_javascript", new Ext(".js", Category.TEXT));
        ext.put("extension_python", new Ext(".py", Category.TEXT));
        ext.put("extension_go", new Ext(".go", Category.TEXT));
        ext.put("extension_cplusplus", new Ext(".cpp", Category.TEXT));
        ext.put("extension_cplusplus_source", new Ext(".cpp", Category.TEXT));
        ext.put("extension_cplusplus_header", new Ext(".hpp", Category.TEXT));
        ext.put("extension_csharp", new Ext(".cs", Category.TEXT));
        ext.put("extension_c", new Ext(".c", Category.TEXT));
        ext.put("extension_c_source", new Ext(".c", Category.TEXT));
        ext.put("extension_c_header", new Ext(".h", Category.TEXT));
        ext.put("extension_rust", new Ext(".rs", Category.TEXT));
        ext.put("extension_php", new Ext(".php", Category.TEXT));
        ext.put("extension_css", new Ext(".css", Category.TEXT));
        ext.put("extension_html", new Ext(".html", Category.XMLTEXT));
        ext.put("extension_html_normal", new Ext(".html", Category.XMLTEXT));
        ext.put("extension_html_old", new Ext(".htm", Category.XMLTEXT));
        ext.put("extension_ruby", new Ext(".rb", Category.TEXT));
        ext.put("extension_sql", new Ext(".sql", Category.TEXT));
        ext.put("extension_shellscript", new Ext(".sh", Category.TEXT));
        ext.put("extension_powershellscript", new Ext(".ps1", Category.TEXT));
        ext.put("extension_ms_dos_script", new Ext(".bat", Category.TEXT));
        ext.put("extension_yaml", new Ext(".yml", Category.TEXT));
        ext.put("extension_yaml_normal", new Ext(".yml", Category.TEXT));
        ext.put("extension_yaml_othername", new Ext(".yaml", Category.TEXT));
        ext.put("extension_office", new Ext(".docx", Category.OFFICE_WORD));
        ext.put("extension_office_word", new Ext(".docx", Category.OFFICE_WORD));
        ext.put("extension_office_word_normal", new Ext(".docx", Category.OFFICE_WORD));
        ext.put("extension_office_word_macro", new Ext(".docm", Category.OFFICE_WORD));
        ext.put("extension_office_word_old", new Ext(".doc", Category.OFFICE_WORD));
        ext.put("extension_office_excel", new Ext(".xlsx", Category.OFFICE_EXCEL));
        ext.put("extension_office_excel_normal", new Ext(".xlsx", Category.OFFICE_EXCEL));
        ext.put("extension_office_excel_macro", new Ext(".xlsm", Category.OFFICE_EXCEL));
        ext.put("extension_office_excel_old", new Ext(".xls", Category.OFFICE_EXCEL));
        ext.put("extension_office_powerpoint", new Ext(".pptx", Category.OFFICE_PPT));
        ext.put("extension_office_powerpoint_normal", new Ext(".pptx", Category.OFFICE_PPT));
        ext.put("extension_office_powerpoint_macro", new Ext(".pptm", Category.OFFICE_PPT));
        ext.put("extension_office_powerpoint_old", new Ext(".ppt", Category.OFFICE_PPT));
        ext.put("extension_image", new Ext(".png", Category.IMAGE_PNG));
        ext.put("extension_png", new Ext(".png", Category.IMAGE_PNG));
        ext.put("extension_jpeg", new Ext(".jpeg", Category.IMAGE_JPEG));
        ext.put("extension_jpeg_othername", new Ext(".jpeg", Category.IMAGE_JPEG));
        ext.put("extension_jpeg_normal", new Ext(".jpg", Category.IMAGE_JPEG));
        ext.put("extension_gif", new Ext(".gif", Category.IMAGE_GIF));
        ext.put("extension_svg", new Ext(".svg", Category.XMLTEXT));
        ext.put("extension_movie", new Ext(".mp4", Category.BIN));
        ext.put("extension_mp4", new Ext(".mp4", Category.BIN));
        ext.put("extension_mov", new Ext(".mov", Category.BIN));
        ext.put("extension_avi", new Ext(".avi", Category.BIN));
        ext.put("extension_webm", new Ext(".webm", Category.BIN));
        ext.put("extension_wmv", new Ext(".wmv", Category.BIN));
        ext.put("extension_voice", new Ext(".wav", Category.AUDIO_WAV));
        ext.put("extension_wav", new Ext(".wav", Category.AUDIO_WAV));
        ext.put("extension_aiff", new Ext(".aiff", Category.AUDIO_AIFF));
        ext.put("extension_mp3", new Ext(".mp3", Category.BIN));
        ext.put("extension_aac", new Ext(".m4a", Category.BIN));
        ext.put("extension_m4a", new Ext(".m4a", Category.BIN));
        ext.put("extension_adts", new Ext(".aac", Category.BIN));
        ext.put("extension_flac", new Ext(".flac", Category.BIN));
        return Map.copyOf(ext);
    }

    private static Map<String, Enc> encodings() {
        Map<String, Enc> enc = new HashMap<>();
        // filedata_root: the representative is its first descendant leaf in catalog order (encoding_utf_8).
        enc.put("filedata_root", new Enc("UTF-8", false));
        enc.put("file_encoding", new Enc("UTF-8", false));
        enc.put("encoding_utf", new Enc("UTF-8", false));
        enc.put("encoding_utf_8", new Enc("UTF-8", false));
        enc.put("encoding_utf8_bom", new Enc("UTF-8", true));
        enc.put("encoding_utf16", new Enc("UTF-16", false));
        enc.put("encoding_japan", new Enc("Shift_JIS", false));
        enc.put("encoding_shift_jis", new Enc("Shift_JIS", false));
        enc.put("encoding_cp932", new Enc("windows-31j", false));
        return Map.copyOf(enc);
    }
}
