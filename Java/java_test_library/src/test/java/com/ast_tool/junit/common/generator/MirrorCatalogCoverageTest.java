package com.ast_tool.junit.common.generator;

import com.ast_tool.junit.common.container.ContainerSizeResolver;
import com.ast_tool.junit.common.model.DataRole;
import com.ast_tool.junit.common.model.TestDataInstruction;
import com.ast_tool.junit.common.model.UnrepresentableValueException;
import com.ast_tool.junit.common.util.CsvUtil;
import org.junit.jupiter.api.Test;

import java.nio.file.Files;
import java.nio.file.Path;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.function.Supplier;

import static org.junit.jupiter.api.Assertions.*;

/**
 * Checks that every Mirror ID of the catalogs in Docs/10_DataMaster has a value (R-8).
 * File-related IDs (filedata_root of X, filename_length / filevolume_size of Y, the filetype category of Z,
 * and the file pairs of z_x_element) are generated as FILE values and are checked separately.
 */
class MirrorCatalogCoverageTest {

    private static final Path CATALOG = Path.of("..", "..", "Docs", "10_DataMaster");

    private final MirrorXValueGenerator x = new MirrorXValueGenerator();
    private final MirrorYValueGenerator y = new MirrorYValueGenerator();
    private final MirrorZValueGenerator z = new MirrorZValueGenerator();
    private final MirrorValueResolver resolver = new MirrorValueResolver();
    private final ContainerSizeResolver containers = new ContainerSizeResolver();

    @Test
    void everyXIdHasASeed() {
        Set<String> filedata = new HashSet<>();
        for (Map<String, String> row : read("mirror_x_axis.csv")) {
            String id = row.get("x_id");
            if ("filedata_root".equals(row.get("root_id"))) {
                filedata.add(id);
                continue;
            }
            assertFalse(x.seed(id).isEmpty(), id);
        }
        assertEquals(filedata, MirrorXValueGenerator.FILEDATA_IDS);
    }

    @Test
    void everyYIdIsGenerated() {
        for (Map<String, String> row : read("mirror_y_axis.csv")) {
            String root = row.get("root_id");
            String id = row.get("y_id");
            switch (root) {
                case "value_length" -> {
                    assertGenerates(id, () -> y.generate(instruction("STRING", "-", id, "-", "2", "6", "-"), id));
                    assertGenerates(id, () -> y.generate(instruction("NUMBER", "-", id, "-", "1", "100", "-"), id));
                    assertGenerates(id, () -> y.generate(instruction("DECIMAL", "-", id, "-", "0.5", "100", "2"), id));
                }
                case "digit_length" -> {
                    assertGenerates(id, () -> y.generate(instruction("NUMBER", "-", id, "-", "1", "5", "-"), id));
                    assertGenerates(id, () -> y.generate(instruction("DECIMAL", "-", id, "-", "1", "5", "2"), id));
                }
                case "array_length" -> assertDoesNotThrow(
                        () -> containers.resolve(instruction("COLLECTION", "-", id, "-", "1", "5", "-")),
                        id
                );
                case "filename_length", "filevolume_size" -> {
                    // Generated as FILE values.
                }
                default -> fail("Unknown Y root: " + root);
            }
        }
    }

    @Test
    void everyZIdIsGenerated() {
        Set<String> filetype = new HashSet<>();
        for (Map<String, String> row : read("mirror_z_axis.csv")) {
            String id = row.get("z_id");
            if ("Nothing".equals(id)) {
                continue;
            }
            if ("filetype".equals(row.get("category_id"))) {
                filetype.add(id);
                assertTrue(MirrorZValueGenerator.isFileType(id), id);
                continue;
            }
            assertFalse(MirrorZValueGenerator.isFileType(id), id);
            assertGenerates(id, () -> z.generate(instruction("STRING", "-", "-", id, "1", "10", "-"), id));
        }
        assertEquals(filetype, MirrorZValueGenerator.FILE_TYPE_IDS);
    }

    @Test
    void everyXzPairOfTheCatalogIsDefined() {
        Set<String> catalogPairs = new HashSet<>();
        for (Map<String, String> row : read("z_x_element.csv")) {
            String zId = row.get("z_id");
            String xId = row.get("x_id");
            if (MirrorZValueGenerator.isFileType(zId) || MirrorXValueGenerator.FILEDATA_IDS.contains(xId)) {
                continue;
            }
            catalogPairs.add(zId + "|" + xId);
            assertTrue(MirrorCombinations.isXzPair(zId, xId), zId + " + " + xId);
            assertGenerates(zId + " + " + xId,
                    () -> resolver.resolve(instruction("STRING", xId, "-", zId, "1", "40", "-")));
        }

        Set<String> runtimePairs = new HashSet<>();
        MirrorCombinations.X_FOR_Z.forEach((zId, xs) -> xs.forEach(xId -> runtimePairs.add(zId + "|" + xId)));
        assertEquals(catalogPairs, runtimePairs);
    }

    @Test
    void everyZWithYOfTheCatalogIsDefined() {
        Set<String> zWithY = new HashSet<>();
        for (Map<String, String> row : read("z_x_element.csv")) {
            String zId = row.get("z_id");
            if (!row.get("memo").contains("Yあり") || MirrorZValueGenerator.isFileType(zId)) {
                continue;
            }
            zWithY.add(zId);
            String xId = row.get("x_id");
            for (String yId : List.of("length_min", "length_max", "length_max_plus_1", "length_normal_mid")) {
                assertGenerates(zId + " + " + yId,
                        () -> resolver.resolve(instruction("STRING", "-", yId, zId, "5", "20", "-")));
                assertGenerates(zId + " + " + xId + " + " + yId,
                        () -> resolver.resolve(instruction("STRING", xId, yId, zId, "5", "20", "-")));
            }
        }
        assertEquals(zWithY, MirrorCombinations.FILLER_FOR_Z_WITH_Y.keySet());
    }

    private static void assertGenerates(String id, Supplier<?> generation) {
        try {
            generation.get();
        } catch (UnrepresentableValueException e) {
            // A property of the type or the boundary, not a missing implementation.
        } catch (RuntimeException e) {
            fail("Mirror ID is not generated: " + id + " (" + e.getMessage() + ")", e);
        }
    }

    static TestDataInstruction instruction(
            String conv,
            String mirrorX,
            String mirrorY,
            String mirrorZ,
            String min,
            String max,
            String fraction
    ) {
        return new TestDataInstruction(
                "C1",
                "v",
                "t",
                DataRole.TARGET,
                conv,
                mirrorX,
                mirrorY,
                mirrorZ,
                min,
                max,
                "-",
                "-",
                fraction,
                true,
                "-",
                "",
                List.of("A", "B")
        );
    }

    private static List<Map<String, String>> read(String file) {
        Path path = CATALOG.resolve(file);
        assertTrue(Files.exists(path), "Catalog not found: " + path.toAbsolutePath());
        List<List<String>> rows = CsvUtil.read(path);
        List<String> header = rows.get(0);
        List<Map<String, String>> result = new ArrayList<>();
        for (int i = 1; i < rows.size(); i++) {
            List<String> values = rows.get(i);
            if (values.stream().allMatch(String::isBlank)) {
                continue;
            }
            Map<String, String> row = new HashMap<>();
            for (int c = 0; c < header.size(); c++) {
                row.put(header.get(c).trim(), c < values.size() ? values.get(c) : "");
            }
            result.add(row);
        }
        return result;
    }
}
