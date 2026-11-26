package com.ast_tool.junit.common;

import com.ast_tool.junit.common.model.TestDataMode;
import com.ast_tool.junit.common.model.UnrepresentableReason;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.io.TempDir;

import java.math.BigDecimal;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.List;

import static org.junit.jupiter.api.Assertions.*;

class TestDataRuntimeTest {

    static final String HEADER =
            "CaseNo,dataId,targetId,dataRole,convModel,mirrorX,mirrorY,mirrorZ,"
                    + "validationMin,validationMax,validationMinInclusive,validationMaxInclusive,validationFraction,"
                    + "nullable,referenceType,fixedValue,referenceValues";

    static final String REPLAY_HEADER =
            "CaseNo,dataId,targetId,dataRole,convModel,mirrorX,mirrorY,mirrorZ,"
                    + "validationMin,validationMax,validationMinInclusive,validationMaxInclusive,validationFraction,"
                    + "nullable,referenceType,elementIndex,valueState,actualValue,actualLength,runMode,reason";

    @TempDir
    Path temp;

    @Test
    void generateYMaxPlusOneAndWriteEvidence() throws Exception {
        Path instruction = writeInstruction(
                "UTAPI-1,request.dbPort,target-1,TARGET,NUMBER,-,6:length_max_plus_1,-,1,65535,-,-,-,false,java.lang.Integer,,"
        );
        Path evidence = temp.resolve("evidence.csv");

        try (TestDataRuntime runtime = runtime(instruction, evidence)) {
            TestValue<Integer> value = runtime.getValue("UTAPI-1", "request.dbPort", Integer.class);
            assertEquals(TestValue.State.VALUE, value.state());
            assertEquals(65536, value.value());
        }

        String csv = Files.readString(evidence, StandardCharsets.UTF_8);
        assertTrue(csv.startsWith(REPLAY_HEADER));
        assertTrue(csv.contains("65536"));
    }

    @Test
    void distinguishNullAndEmpty() throws Exception {
        Path instruction = writeInstruction(
                "UTAPI-1,request.name,target-1,TARGET,STRING,-,1:length_null,-,-1,-1,-,-,-,false,java.lang.String,,",
                "UTAPI-2,request.name,target-2,TARGET,STRING,-,2:length_empty,-,-1,-1,-,-,-,false,java.lang.String,,"
        );

        try (TestDataRuntime runtime = runtime(instruction, null)) {
            TestValue<String> nullValue = runtime.getValue("UTAPI-1", "request.name", String.class);
            assertEquals(TestValue.State.NULL, nullValue.state());
            assertNull(nullValue.value());

            TestValue<String> emptyValue = runtime.getValue("UTAPI-2", "request.name", String.class);
            assertEquals(TestValue.State.EMPTY, emptyValue.state());
            assertEquals("", emptyValue.value());
        }
    }

    @Test
    void generateStringBoundary() throws Exception {
        Path instruction = writeInstruction(
                "UTAPI-1,request.name,target-1,TARGET,STRING,-,5:length_max,-,1,5,-,-,-,false,java.lang.String,,"
        );

        try (TestDataRuntime runtime = runtime(instruction, null)) {
            assertEquals("AAAAA", runtime.getValue("UTAPI-1", "request.name", String.class).value());
        }
    }

    @Test
    void replayUsesRecordedActualValueWithoutRegeneration() throws Exception {
        Path instruction = writeInstruction(
                "UTAPI-1,request.dbPort,target-1,TARGET,NUMBER,-,6:length_max_plus_1,-,1,65535,-,-,-,false,java.lang.Integer,,"
        );
        Path replay = writeReplay(
                "UTAPI-1,request.dbPort,target-1,TARGET,NUMBER,-,6:length_max_plus_1,-,1,65535,-,-,-,false,java.lang.Integer,-1,VALUE,777,3,GENERATE,"
        );

        try (TestDataRuntime runtime = replayRuntime(instruction, replay)) {
            assertEquals(777, runtime.getValue("UTAPI-1", "request.dbPort", Integer.class).value());
        }
    }

    @Test
    void replayMissingValueFailsFast() throws Exception {
        Path instruction = writeInstruction(
                "UTAPI-1,request.dbPort,target-1,TARGET,NUMBER,-,6:length_max_plus_1,-,1,65535,-,-,-,false,java.lang.Integer,,"
        );
        Path replay = writeReplay();

        try (TestDataRuntime runtime = replayRuntime(instruction, replay)) {
            IllegalStateException ex = assertThrows(
                    IllegalStateException.class,
                    () -> runtime.getValue("UTAPI-1", "request.dbPort", Integer.class)
            );
            assertTrue(ex.getMessage().contains("fallback is forbidden"));
        }
    }

    @Test
    void replayRestoresUnrepresentable() throws Exception {
        Path instruction = writeInstruction(
                "UTAPI-1,request.dbPort,target-1,TARGET,NUMBER,37:hw_alphanum,-,-,-,-,-,-,-,false,java.lang.Integer,,"
        );
        Path replay = writeReplay(
                "UTAPI-1,request.dbPort,target-1,TARGET,NUMBER,37:hw_alphanum,-,-,-,-,-,-,-,false,java.lang.Integer,-1,UNREPRESENTABLE,AbC123,-1,GENERATE,NOT_CONVERTIBLE: 'AbC123' cannot be converted"
        );

        try (TestDataRuntime runtime = replayRuntime(instruction, replay)) {
            TestValue<Integer> value = runtime.getValue("UTAPI-1", "request.dbPort", Integer.class);
            assertEquals(TestValue.State.UNREPRESENTABLE, value.state());
            assertEquals(UnrepresentableReason.NOT_CONVERTIBLE, value.reason());
        }
    }

    @Test
    void xSeedIsDeterministic() throws Exception {
        Path instruction = writeInstruction(
                "UTAPI-1,request.name,target-1,TARGET,STRING,37:hw_alpha,-,-,-1,-1,-,-,-,false,java.lang.String,,",
                "UTAPI-2,request.name,target-1,TARGET,STRING,37:hw_alphanum,-,-,-1,-1,-,-,-,false,java.lang.String,,"
        );

        try (TestDataRuntime runtime = runtime(instruction, null)) {
            assertEquals("AbC", runtime.getValue("UTAPI-1", "request.name", String.class).value());
            // A branch node: the first code point of each descendant leaf (hw_alpha, hw_numeric_char).
            assertEquals("A1", runtime.getValue("UTAPI-2", "request.name", String.class).value());
        }
    }

    @Test
    void arbitraryProjectObjectConversionIsRejected() throws Exception {
        Path instruction = writeInstruction(
                "UTAPI-1,request.name,target-1,TARGET,STRING,37:hw_alphanum,-,-,-1,-1,-,-,-,false,java.lang.String,,"
        );

        try (TestDataRuntime runtime = runtime(instruction, null)) {
            assertThrows(
                    IllegalStateException.class,
                    () -> runtime.getValue("UTAPI-1", "request.name", ProjectDto.class)
            );
        }
    }

    @Test
    void secondRequestReusesValueWithoutNewEvidence() throws Exception {
        Path instruction = writeInstruction(
                "UTAPI-1,request.name,target-1,TARGET,STRING,37:hw_alphanum,-,-,-1,-1,-,-,-,false,java.lang.String,,"
        );
        Path evidence = temp.resolve("evidence.csv");

        try (TestDataRuntime runtime = runtime(instruction, evidence)) {
            String first = runtime.getValue("UTAPI-1", "request.name", String.class).value();
            String second = runtime.getValue("UTAPI-1", "request.name", String.class).value();
            assertEquals(first, second);
        }

        List<String> lines = Files.readAllLines(evidence, StandardCharsets.UTF_8);
        assertEquals(2, lines.size(), "header and one data row");
    }

    @Test
    void valueThatTheTypeCannotHoldIsUnrepresentable() throws Exception {
        Path instruction = writeInstruction(
                "UTAPI-1,request.dbPort,target-1,TARGET,NUMBER,37:hw_alphanum,-,-,-,-,-,-,-,false,java.lang.Integer,,"
        );
        Path evidence = temp.resolve("evidence.csv");

        try (TestDataRuntime runtime = runtime(instruction, evidence)) {
            TestValue<Integer> value = runtime.getValue("UTAPI-1", "request.dbPort", Integer.class);
            assertEquals(TestValue.State.UNREPRESENTABLE, value.state());
            assertEquals(UnrepresentableReason.NOT_CONVERTIBLE, value.reason());
            assertFalse(value.isUsable());
            assertThrows(IllegalStateException.class, value::value);
        }

        String csv = Files.readString(evidence, StandardCharsets.UTF_8);
        assertTrue(csv.contains("UNREPRESENTABLE"));
        assertTrue(csv.contains("NOT_CONVERTIBLE"));
    }

    @Test
    void nullToPrimitiveIsUnrepresentable() throws Exception {
        Path instruction = writeInstruction(
                "UTAPI-1,request.count,target-1,TARGET,NUMBER,-,1:length_null,-,-,-,-,-,-,true,int,,"
        );

        try (TestDataRuntime runtime = runtime(instruction, null)) {
            TestValue<Integer> primitive = runtime.getValue("UTAPI-1", "request.count", int.class);
            assertEquals(UnrepresentableReason.NULL_TO_PRIMITIVE, primitive.reason());

            TestValue<Integer> boxed = runtime.getValue("UTAPI-1", "request.count", Integer.class);
            assertEquals(TestValue.State.NULL, boxed.state());
        }
    }

    @Test
    void undefinedBoundaryIsUnrepresentable() throws Exception {
        Path instruction = writeInstruction(
                "UTAPI-1,request.name,target-1,TARGET,STRING,-,3:length_min,-,-,10,-,-,-,false,java.lang.String,,"
        );

        try (TestDataRuntime runtime = runtime(instruction, null)) {
            TestValue<String> value = runtime.getValue("UTAPI-1", "request.name", String.class);
            assertEquals(UnrepresentableReason.BOUNDARY_UNDEFINED, value.reason());
        }
    }

    @Test
    void negativeLengthIsUnrepresentable() throws Exception {
        Path instruction = writeInstruction(
                "UTAPI-1,request.name,target-1,TARGET,STRING,-,4:length_min_minus_1,-,0,10,-,-,-,false,java.lang.String,,"
        );

        try (TestDataRuntime runtime = runtime(instruction, null)) {
            TestValue<String> value = runtime.getValue("UTAPI-1", "request.name", String.class);
            assertEquals(UnrepresentableReason.NEGATIVE_SIZE, value.reason());
        }
    }

    @Test
    void charLongerThanOneIsUnrepresentable() throws Exception {
        Path instruction = writeInstruction(
                "UTAPI-1,request.code,target-1,TARGET,CHAR,37:hw_alphanum,-,-,-,-,-,-,-,false,char,,"
        );

        try (TestDataRuntime runtime = runtime(instruction, null)) {
            TestValue<Character> value = runtime.getValue("UTAPI-1", "request.code", char.class);
            assertEquals(UnrepresentableReason.CHAR_LENGTH, value.reason());
        }
    }

    @Test
    void exclusiveBoundariesUseTheNearestValue() throws Exception {
        Path instruction = writeInstruction(
                "N1,v,t,TARGET,NUMBER,-,3:length_min,-,0,100,0,-,-,false,java.lang.Integer,,",
                "N2,v,t,TARGET,NUMBER,-,4:length_min_minus_1,-,0,100,0,-,-,false,java.lang.Integer,,",
                "N3,v,t,TARGET,NUMBER,-,5:length_max,-,0,100,-,0,-,false,java.lang.Integer,,",
                "N4,v,t,TARGET,NUMBER,-,6:length_max_plus_1,-,0,100,-,0,-,false,java.lang.Integer,,",
                "D1,v,t,TARGET,DECIMAL,-,3:length_min,-,0,100,0,-,2,false,java.math.BigDecimal,,",
                "D2,v,t,TARGET,DECIMAL,-,3:length_min,-,0.5,100,0,-,-,false,java.math.BigDecimal,,",
                "D3,v,t,TARGET,DECIMAL,-,4:length_min_minus_1,-,0.5,100,-,-,-,false,java.math.BigDecimal,,"
        );

        try (TestDataRuntime runtime = runtime(instruction, null)) {
            assertEquals(1, runtime.getValue("N1", "v", Integer.class).value());
            assertEquals(0, runtime.getValue("N2", "v", Integer.class).value());
            assertEquals(99, runtime.getValue("N3", "v", Integer.class).value());
            assertEquals(100, runtime.getValue("N4", "v", Integer.class).value());
            assertEquals(0, new BigDecimal("0.01").compareTo(runtime.getValue("D1", "v", BigDecimal.class).value()));
            assertEquals(0, new BigDecimal("0.6").compareTo(runtime.getValue("D2", "v", BigDecimal.class).value()));
            assertEquals(0, new BigDecimal("0.4").compareTo(runtime.getValue("D3", "v", BigDecimal.class).value()));
        }
    }

    private TestDataRuntime runtime(Path instruction, Path evidence) {
        TestDataRuntime.Builder builder = TestDataRuntime.builder()
                .instructionCsv(instruction)
                .mode(TestDataMode.GENERATE);
        if (evidence != null) {
            builder.evidenceOutputCsv(evidence);
        }
        return builder.build();
    }

    private TestDataRuntime replayRuntime(Path instruction, Path replay) {
        return TestDataRuntime.builder()
                .instructionCsv(instruction)
                .replayInputCsv(replay)
                .mode(TestDataMode.REPLAY)
                .build();
    }

    private Path writeInstruction(String... rows) throws Exception {
        Path path = temp.resolve("instruction-" + System.nanoTime() + ".csv");
        Files.writeString(path, HEADER + "\n" + String.join("\n", rows) + "\n", StandardCharsets.UTF_8);
        return path;
    }

    private Path writeReplay(String... rows) throws Exception {
        Path path = temp.resolve("replay-" + System.nanoTime() + ".csv");
        String body = rows.length == 0 ? "" : String.join("\n", rows) + "\n";
        Files.writeString(path, REPLAY_HEADER + "\n" + body, StandardCharsets.UTF_8);
        return path;
    }

    private static final class ProjectDto {
    }
}
