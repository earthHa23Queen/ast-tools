package com.ast_tool.junit.common.file;

import com.ast_tool.junit.common.model.DataRole;
import com.ast_tool.junit.common.model.FileBlockedException;
import com.ast_tool.junit.common.model.TestDataInstruction;
import com.ast_tool.junit.common.util.CsvUtil;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.io.TempDir;

import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.List;

import static org.junit.jupiter.api.Assertions.*;

class FileValueGeneratorTest {

    private static final Path CATALOG = Path.of("..", "..", "Docs", "10_DataMaster");

    private final FileValueGenerator blocking = new FileValueGenerator(new SafetyValve(null, null));

    @Test
    void defaultIsUtf8Text() {
        FilePlan plan = blocking.plan(file("-", "-", "-", "-", "-"));
        assertEquals("testfile.txt", plan.fileName());
        assertEquals("mirror_test", new String(plan.content(), StandardCharsets.UTF_8));
    }

    @Test
    void extensionAndCategory() {
        assertEquals("testfile.csv", blocking.plan(file("extension_csv", "-", "-", "-", "-")).fileName());
        assertTrue(new String(blocking.plan(file("extension_csv", "-", "-", "-", "-")).content(),
                StandardCharsets.UTF_8).contains(","));

        byte[] png = blocking.plan(file("extension_png", "-", "-", "-", "-")).content();
        assertEquals((byte) 0x89, png[0]);
        assertEquals('P', png[1]);

        byte[] docx = blocking.plan(file("extension_office_word_normal", "-", "-", "-", "-")).content();
        assertEquals('P', docx[0]); // OOXML is a zip
        assertEquals('K', docx[1]);
    }

    @Test
    void encodingChangesTheCharset() {
        FilePlan utf16 = blocking.plan(file("encoding_utf16", "-", "-", "-", "-"));
        assertEquals("mirror_test", new String(utf16.content(), StandardCharsets.UTF_16));

        FilePlan bom = blocking.plan(file("encoding_utf8_bom", "-", "-", "-", "-"));
        assertEquals((byte) 0xEF, bom.content()[0]);
        assertEquals((byte) 0xBB, bom.content()[1]);
        assertEquals((byte) 0xBF, bom.content()[2]);
    }

    @Test
    void officeFilesComeFromTheSamples() {
        byte[] doc = blocking.plan(file("extension_office_word_old", "-", "-", "-", "-")).content();
        // Legacy binary Office files are OLE2 compound documents (D0 CF 11 E0).
        assertEquals((byte) 0xD0, doc[0]);
        assertEquals((byte) 0xCF, doc[1]);

        FilePlan xlsm = blocking.plan(file("extension_office_excel_macro", "-", "-", "-", "-"));
        assertEquals("testfile.xlsm", xlsm.fileName());
        assertEquals('P', xlsm.content()[0]);

        FilePlan merged = blocking.plan(file("-", "-", "excel_merged_cells", "-", "-"));
        assertEquals("testfile.xlsx", merged.fileName());
        assertEquals('P', merged.content()[0]);
    }

    @Test
    void filenameAndVolume() {
        assertEquals("aaaaa.txt",
                blocking.plan(file("-", "filename_length_max", "-", "1", "5")).fileName());
        assertEquals(10,
                blocking.plan(file("-", "filevolume_max", "-", "1", "10")).content().length);
        assertEquals("CON",
                blocking.plan(file("-", "-", "filename_reserved_device_name", "-", "-")).fileName());
    }

    @Test
    void dangerousZIsBlockedByDefault() {
        for (String zId : SafetyValve.DANGEROUS_Z) {
            assertThrows(FileBlockedException.class,
                    () -> blocking.plan(file("-", "-", zId, "-", "-")), zId);
        }
    }

    @Test
    void dangerousZIsAllowedWhenPermitted(@TempDir Path temp) throws Exception {
        Path allow = temp.resolve("allow");
        Files.writeString(allow, "ok");
        FileValueGenerator allowed = new FileValueGenerator(new SafetyValve(null, allow));
        FilePlan plan = allowed.plan(file("-", "-", "file_security_zip_bomb", "-", "-"));
        assertNotNull(plan.content());
    }

    @Test
    void everyFileCatalogIdIsGeneratedOrGated() {
        for (String xId : read("mirror_x_axis.csv", "x_id", "root_id", "filedata_root")) {
            assertNotNull(blocking.plan(file(xId, "-", "-", "-", "-")).content(), xId);
        }
        for (List<String> row : rows("mirror_z_axis.csv")) {
            String zId = row.get(indexOf("mirror_z_axis.csv", "z_id"));
            String category = row.get(indexOf("mirror_z_axis.csv", "category_id"));
            if (!"filetype".equals(category) || "Nothing".equals(zId)) {
                continue;
            }
            try {
                blocking.plan(file("-", "-", zId, "1", "40"));
            } catch (FileBlockedException e) {
                assertTrue(SafetyValve.isDangerous(zId), zId);
            }
        }
    }

    private static TestDataInstruction file(String x, String y, String z, String min, String max) {
        return new TestDataInstruction(
                "C1", "f", "t", DataRole.TARGET, "FILE",
                x, y, z, min, max, "-", "-", "-", false, "java.io.File", "", List.of());
    }

    // --- catalog reading ---

    private static List<List<String>> rows(String file) {
        return CsvUtil.read(CATALOG.resolve(file));
    }

    private static int indexOf(String file, String column) {
        List<String> header = rows(file).get(0);
        for (int i = 0; i < header.size(); i++) {
            if (header.get(i).trim().equals(column)) {
                return i;
            }
        }
        throw new IllegalStateException("No column " + column + " in " + file);
    }

    private static List<String> read(String file, String idColumn, String filterColumn, String filterValue) {
        List<List<String>> rows = rows(file);
        int id = indexOf(file, idColumn);
        int filter = indexOf(file, filterColumn);
        return rows.subList(1, rows.size()).stream()
                .filter(r -> !r.stream().allMatch(String::isBlank))
                .filter(r -> filter < r.size() && r.get(filter).equals(filterValue))
                .map(r -> r.get(id))
                .toList();
    }
}
