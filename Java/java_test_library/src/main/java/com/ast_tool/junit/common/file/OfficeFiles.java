package com.ast_tool.junit.common.file;

import com.ast_tool.junit.common.generator.MirrorZValueGenerator;

import java.io.IOException;
import java.io.InputStream;

/**
 * Office files come from fixed harmless samples in {@code src/main/resources/mirror-samples/office}.
 * They were created once with Word / Excel / PowerPoint, with the document information (author etc.) removed.
 * The runtime only copies their bytes, so the result is deterministic and no Office library is needed.
 *
 * <ul>
 *   <li>word / excel / powerpoint + suffix: .docx .docm .doc / .xlsx .xlsm .xls / .pptx .pptm .ppt</li>
 *   <li>Excel patterns of Mirror Z: excel_multiple_sheets, excel_empty_sheets, excel_merged_cells,
 *       excel_formula_cells, excel_date_cells, excel_hidden_sheets, excel_password-protected_files (.xlsx)</li>
 * </ul>
 * Macro variants (.docm / .xlsm / .pptm) are saved in the macro-enabled format but contain no macro.
 */
final class OfficeFiles {

    private static final String DIR = "/mirror-samples/office/";

    private OfficeFiles() {
    }

    static byte[] word(String suffix) {
        return sample("word" + suffix.toLowerCase());
    }

    static byte[] excel(String zId, String suffix) {
        if (zId != null && MirrorZValueGenerator.EXCEL_IDS.contains(zId)) {
            return sample(zId + ".xlsx");
        }
        return sample("excel" + suffix.toLowerCase());
    }

    static byte[] powerpoint(String suffix) {
        return sample("powerpoint" + suffix.toLowerCase());
    }

    private static byte[] sample(String name) {
        try (InputStream in = OfficeFiles.class.getResourceAsStream(DIR + name)) {
            if (in == null) {
                throw new IllegalStateException("Office sample not found: " + DIR + name);
            }
            return in.readAllBytes();
        } catch (IOException e) {
            throw new IllegalStateException("Failed to read Office sample: " + DIR + name, e);
        }
    }
}
