package com.ast_tool.junit.common;

import com.ast_tool.junit.common.file.SafetyValve;
import com.ast_tool.junit.common.model.TestDataMode;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.io.TempDir;

import java.io.File;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;

import static org.junit.jupiter.api.Assertions.*;

class FileRuntimeTest {

    @TempDir
    Path temp;

    @Test
    void fileValueIsWrittenAndReturnedAsFile() throws Exception {
        Path instruction = writeInstruction(
                "C1,doc,t,TARGET,FILE,extension_csv,-,-,-,-,-,-,-,false,java.io.File,,"
        );
        try (TestDataRuntime runtime = runtime(instruction, temp.resolve("evidence.csv"), null)) {
            TestValue<File> value = runtime.getValue("C1", "doc", File.class);
            assertEquals(TestValue.State.VALUE, value.state());
            assertTrue(value.value().exists());
            assertTrue(value.value().getName().endsWith(".csv"));
            assertTrue(new String(Files.readAllBytes(value.value().toPath()), StandardCharsets.UTF_8).contains(","));
        }
    }

    @Test
    void fileValueCanBeReturnedAsPath() throws Exception {
        Path instruction = writeInstruction(
                "C1,doc,t,TARGET,FILE,-,-,-,-,-,-,-,-,false,java.nio.file.Path,,"
        );
        try (TestDataRuntime runtime = runtime(instruction, null, null)) {
            TestValue<Path> value = runtime.getValue("C1", "doc", Path.class);
            assertEquals(TestValue.State.VALUE, value.state());
            assertTrue(Files.exists(value.value()));
        }
    }

    @Test
    void filenameNullMakesTheValueNull() throws Exception {
        Path instruction = writeInstruction(
                "C1,doc,t,TARGET,FILE,-,filename_null,-,-,-,-,-,-,true,java.io.File,,"
        );
        try (TestDataRuntime runtime = runtime(instruction, null, null)) {
            TestValue<File> value = runtime.getValue("C1", "doc", File.class);
            assertEquals(TestValue.State.NULL, value.state());
            assertNull(value.value());
        }
    }

    @Test
    void dangerousFileIsBlockedByDefault() throws Exception {
        Path instruction = writeInstruction(
                "C1,doc,t,TARGET,FILE,-,-,file_security_zip_bomb,-,-,-,-,-,false,java.io.File,,"
        );
        try (TestDataRuntime runtime = runtime(instruction, temp.resolve("evidence.csv"),
                new SafetyValve(null, null))) {
            TestValue<File> value = runtime.getValue("C1", "doc", File.class);
            assertEquals(TestValue.State.BLOCKED, value.state());
            assertThrows(IllegalStateException.class, value::value);
        }
    }

    @Test
    void blockedIsRecordedAndReplayed() throws Exception {
        Path instruction = writeInstruction(
                "C1,doc,t,TARGET,FILE,-,-,file_security_zip_bomb,-,-,-,-,-,false,java.io.File,,"
        );
        Path evidence = temp.resolve("evidence.csv");
        try (TestDataRuntime runtime = runtime(instruction, evidence, new SafetyValve(null, null))) {
            runtime.getValue("C1", "doc", File.class);
        }
        String csv = Files.readString(evidence, StandardCharsets.UTF_8);
        assertTrue(csv.contains("BLOCKED"));

        try (TestDataRuntime runtime = TestDataRuntime.builder()
                .instructionCsv(instruction)
                .replayInputCsv(evidence)
                .mode(TestDataMode.REPLAY)
                .build()) {
            assertEquals(TestValue.State.BLOCKED, runtime.getValue("C1", "doc", File.class).state());
        }
    }

    @Test
    void fileValueIsReplayedFromTheRecordedPath() throws Exception {
        Path instruction = writeInstruction(
                "C1,doc,t,TARGET,FILE,extension_plain_text,-,-,-,-,-,-,-,false,java.io.File,,"
        );
        Path evidence = temp.resolve("evidence.csv");
        String generated;
        try (TestDataRuntime runtime = runtime(instruction, evidence, null)) {
            generated = new String(Files.readAllBytes(
                    runtime.getValue("C1", "doc", File.class).value().toPath()), StandardCharsets.UTF_8);
        }
        try (TestDataRuntime runtime = TestDataRuntime.builder()
                .instructionCsv(instruction)
                .replayInputCsv(evidence)
                .mode(TestDataMode.REPLAY)
                .build()) {
            File replayed = runtime.getValue("C1", "doc", File.class).value();
            assertEquals(generated, new String(Files.readAllBytes(replayed.toPath()), StandardCharsets.UTF_8));
        }
    }

    private TestDataRuntime runtime(Path instruction, Path evidence, SafetyValve valve) {
        TestDataRuntime.Builder builder = TestDataRuntime.builder()
                .instructionCsv(instruction)
                .fileDir(temp.resolve("files"))
                .mode(TestDataMode.GENERATE);
        if (evidence != null) {
            builder.evidenceOutputCsv(evidence);
        }
        if (valve != null) {
            builder.safetyValve(valve);
        } else {
            builder.safetyValve(new SafetyValve(null, null));
        }
        return builder.build();
    }

    private Path writeInstruction(String row) throws Exception {
        Path path = temp.resolve("instruction-" + System.nanoTime() + ".csv");
        Files.writeString(path, TestDataRuntimeTest.HEADER + "\n" + row + "\n", StandardCharsets.UTF_8);
        return path;
    }
}
