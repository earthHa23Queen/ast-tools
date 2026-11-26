package com.ast_tool.junit.common;

import com.ast_tool.junit.common.model.TestDataMode;
import com.ast_tool.junit.common.model.UnrepresentableReason;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.io.TempDir;

import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.Deque;
import java.util.LinkedList;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.TreeMap;

import static org.junit.jupiter.api.Assertions.*;

class ContainerRuntimeTest {

    @TempDir
    Path temp;

    @Test
    void normalListGeneratesThreeElementsAndEvidenceRows() throws Exception {
        Path instruction = writeInstruction(
                "C1,items,target-1,TARGET,COLLECTION,-,-,-,1,255,-,-,-,false,List<String>,,",
                "C1,items[],target-1,NORMAL,STRING,-,-,-,1,255,-,-,-,false,String,,"
        );
        Path evidence = temp.resolve("evidence.csv");

        try (TestDataRuntime runtime = runtime(instruction, evidence)) {
            @SuppressWarnings("unchecked")
            List<String> values = runtime.getValue("C1", "items", List.class).value();
            assertEquals(List.of("test", "test", "test"), values);
        }

        String csv = Files.readString(evidence, StandardCharsets.UTF_8);
        assertTrue(csv.contains("C1,items,target-1,TARGET,COLLECTION"));
        assertTrue(csv.contains("C1,items[],target-1,NORMAL,STRING"));
        assertTrue(csv.contains(",0,VALUE,test,4,"));
        assertTrue(csv.contains(",1,VALUE,test,4,"));
        assertTrue(csv.contains(",2,VALUE,test,4,"));
    }

    @Test
    void emptyListMeansZeroElements() throws Exception {
        Path instruction = writeInstruction(
                "C1,items,target-1,TARGET,COLLECTION,-,2:array_length_empty,-,1,255,-,-,-,false,List<String>,,",
                "C1,items[],target-1,NORMAL,STRING,-,-,-,1,255,-,-,-,false,String,,"
        );

        try (TestDataRuntime runtime = runtime(instruction, null)) {
            TestValue<List> value = runtime.getValue("C1", "items", List.class);
            assertEquals(TestValue.State.EMPTY, value.state());
            assertTrue(value.value().isEmpty());
        }
    }

    @Test
    void nullListMeansContainerIsNull() throws Exception {
        Path instruction = writeInstruction(
                "C1,items,target-1,TARGET,COLLECTION,-,1:array_length_null,-,1,255,-,-,-,true,List<String>,,",
                "C1,items[],target-1,NORMAL,STRING,-,-,-,1,255,-,-,-,false,String,,"
        );

        try (TestDataRuntime runtime = runtime(instruction, null)) {
            TestValue<List> value = runtime.getValue("C1", "items", List.class);
            assertEquals(TestValue.State.NULL, value.state());
            assertNull(value.value());
        }
    }

    @Test
    void javaArrayUsesElementInstruction() throws Exception {
        Path instruction = writeInstruction(
                "C1,args,target-1,TARGET,COLLECTION,-,-,-,1,255,-,-,-,false,String[],,",
                "C1,args[],target-1,NORMAL,STRING,-,-,-,1,255,-,-,-,false,String,,"
        );

        try (TestDataRuntime runtime = runtime(instruction, null)) {
            String[] values = runtime.getValue("C1", "args", String[].class).value();
            assertArrayEquals(new String[]{"test", "test", "test"}, values);
        }
    }

    @Test
    void mapCreatesThreeEntriesWithUniqueKeys() throws Exception {
        Path instruction = writeInstruction(
                "C1,mapping,target-1,TARGET,MAP,-,-,-,1,255,-,-,-,false,\"Map<String,Integer>\",,",
                "C1,mapping{key},target-1,NORMAL,STRING,-,-,-,1,255,-,-,-,false,String,,",
                "C1,mapping{value},target-1,NORMAL,NUMBER,-,-,-,1,18,-,-,-,false,Integer,,"
        );

        try (TestDataRuntime runtime = runtime(instruction, null)) {
            Map<?, ?> values = runtime.getValue("C1", "mapping", Map.class).value();
            assertEquals(3, values.size());
            assertEquals(List.of("test", "test_1", "test_2"), values.keySet().stream().toList());
            assertEquals(List.of(1, 1, 1), values.values().stream().toList());
        }
    }

    @Test
    void setCreatesThreeDistinctElementsForStructuralValidity() throws Exception {
        Path instruction = writeInstruction(
                "C1,tags,target-1,TARGET,SET,-,-,-,1,255,-,-,-,false,Set<String>,,",
                "C1,tags[],target-1,NORMAL,STRING,-,-,-,1,255,-,-,-,false,String,,"
        );

        try (TestDataRuntime runtime = runtime(instruction, null)) {
            Set<?> values = runtime.getValue("C1", "tags", Set.class).value();
            assertEquals(Set.of("test", "test_1", "test_2"), values);
        }
    }

    @Test
    void implementationClassesFollowReferenceType() throws Exception {
        Path instruction = writeInstruction(
                "C1,items,target-1,TARGET,COLLECTION,-,-,-,1,255,-,-,-,false,LinkedList<String>,,",
                "C1,items[],target-1,NORMAL,STRING,-,-,-,1,255,-,-,-,false,String,,",
                "C1,mapping,target-1,NORMAL,MAP,-,-,-,1,255,-,-,-,false,\"TreeMap<String,Integer>\",,",
                "C1,mapping{key},target-1,NORMAL,STRING,-,-,-,1,255,-,-,-,false,String,,",
                "C1,mapping{value},target-1,NORMAL,NUMBER,-,-,-,1,18,-,-,-,false,Integer,,"
        );

        try (TestDataRuntime runtime = runtime(instruction, null)) {
            assertInstanceOf(LinkedList.class, runtime.getValue("C1", "items", LinkedList.class).value());
            assertInstanceOf(TreeMap.class, runtime.getValue("C1", "mapping", TreeMap.class).value());
        }
    }

    @Test
    void containerThatRejectsNullIsUnrepresentable() throws Exception {
        Path instruction = writeInstruction(
                "C1,queue,target-1,TARGET,COLLECTION,-,-,-,1,255,-,-,-,false,Deque<String>,,",
                "C1,queue[],target-1,NORMAL,-,-,-,-,-,-,-,-,-,true,String,,"
        );

        try (TestDataRuntime runtime = runtime(instruction, null)) {
            TestValue<Deque> value = runtime.getValue("C1", "queue", Deque.class);
            assertEquals(UnrepresentableReason.NULL_IN_CONTAINER, value.reason());
        }
    }

    @Test
    void undefinedSizeBoundaryIsUnrepresentable() throws Exception {
        Path instruction = writeInstruction(
                "C1,items,target-1,TARGET,COLLECTION,-,3:array_length_min,-,-,255,-,-,-,false,List<String>,,",
                "C1,items[],target-1,NORMAL,STRING,-,-,-,1,255,-,-,-,false,String,,"
        );

        try (TestDataRuntime runtime = runtime(instruction, null)) {
            TestValue<List> value = runtime.getValue("C1", "items", List.class);
            assertEquals(UnrepresentableReason.BOUNDARY_UNDEFINED, value.reason());
        }
    }

    @Test
    void unrepresentableChildMakesContainerUnrepresentable() throws Exception {
        Path instruction = writeInstruction(
                "C1,items,target-1,TARGET,COLLECTION,-,-,-,1,255,-,-,-,false,List<Integer>,,",
                "C1,items[],target-1,NORMAL,STRING,-,-,-,1,255,-,-,-,false,Integer,,"
        );
        Path evidence = temp.resolve("evidence.csv");

        try (TestDataRuntime runtime = runtime(instruction, evidence)) {
            TestValue<List> value = runtime.getValue("C1", "items", List.class);
            assertEquals(UnrepresentableReason.NOT_CONVERTIBLE, value.reason());
        }

        String csv = Files.readString(evidence, StandardCharsets.UTF_8);
        assertTrue(csv.contains("C1,items,target-1,TARGET,COLLECTION,-,-,-,1,255,-,-,-,false,List<Integer>,-1,VALUE,,3,GENERATE,"));
        assertTrue(csv.contains(",0,UNREPRESENTABLE,test,4,GENERATE,NOT_CONVERTIBLE"));
    }

    @Test
    void secondRequestReturnsNewContainerWithSameValues() throws Exception {
        Path instruction = writeInstruction(
                "C1,items,target-1,TARGET,COLLECTION,-,-,-,1,255,-,-,-,false,List<String>,,",
                "C1,items[],target-1,NORMAL,STRING,-,-,-,1,255,-,-,-,false,String,,"
        );

        try (TestDataRuntime runtime = runtime(instruction, null)) {
            @SuppressWarnings("unchecked")
            List<String> first = runtime.getValue("C1", "items", List.class).value();
            first.clear();
            @SuppressWarnings("unchecked")
            List<String> second = runtime.getValue("C1", "items", List.class).value();
            assertEquals(List.of("test", "test", "test"), second);
        }
    }

    @Test
    void replayRestoresContainerAndChildrenWithoutGenerators() throws Exception {
        Path instruction = writeInstruction(
                "C1,items,target-1,TARGET,COLLECTION,-,-,-,1,255,-,-,-,false,List<String>,,",
                "C1,items[],target-1,NORMAL,STRING,-,-,-,1,255,-,-,-,false,String,,"
        );
        Path replay = temp.resolve("replay.csv");
        Files.writeString(replay,
                TestDataRuntimeTest.REPLAY_HEADER + "\n"
                        + "C1,items,target-1,TARGET,COLLECTION,-,-,-,1,255,-,-,-,false,List<String>,-1,VALUE,,3,GENERATE,\n"
                        + "C1,items[],target-1,NORMAL,STRING,-,-,-,1,255,-,-,-,false,String,0,VALUE,A,1,GENERATE,\n"
                        + "C1,items[],target-1,NORMAL,STRING,-,-,-,1,255,-,-,-,false,String,1,VALUE,B,1,GENERATE,\n"
                        + "C1,items[],target-1,NORMAL,STRING,-,-,-,1,255,-,-,-,false,String,2,VALUE,C,1,GENERATE,\n",
                StandardCharsets.UTF_8);

        try (TestDataRuntime runtime = TestDataRuntime.builder()
                .instructionCsv(instruction)
                .replayInputCsv(replay)
                .mode(TestDataMode.REPLAY)
                .build()) {
            List<?> values = runtime.getValue("C1", "items", List.class).value();
            assertEquals(List.of("A", "B", "C"), values);
        }
    }

    @Test
    void containerSizeIsReturnedWithoutChildInstruction() throws Exception {
        Path instruction = writeInstruction(
                "C1,items,target-1,TARGET,COLLECTION,-,3:array_length_min,-,2,255,-,-,-,true,Annotation[],,"
        );

        try (TestDataRuntime runtime = runtime(instruction, null)) {
            TestValue<Integer> size = runtime.getContainerSize("C1", "items");
            assertEquals(TestValue.State.VALUE, size.state());
            assertEquals(2, size.value());
        }
    }

    @Test
    void containerSizeReturnsEmptyAndNull() throws Exception {
        Path instruction = writeInstruction(
                "C1,empty,target-1,TARGET,COLLECTION,-,2:array_length_empty,-,1,255,-,-,-,true,Annotation[],,",
                "C1,none,target-1,TARGET,MAP,-,1:array_length_null,-,1,255,-,-,-,true,\"Map<String,Object>\",,"
        );

        try (TestDataRuntime runtime = runtime(instruction, null)) {
            TestValue<Integer> empty = runtime.getContainerSize("C1", "empty");
            assertEquals(TestValue.State.EMPTY, empty.state());
            assertEquals(0, empty.value());

            TestValue<Integer> none = runtime.getContainerSize("C1", "none");
            assertEquals(TestValue.State.NULL, none.state());
            assertNull(none.value());
        }
    }

    @Test
    void containerSizeRecordsOnlyTheContainerRow() throws Exception {
        Path instruction = writeInstruction(
                "C1,items,target-1,TARGET,COLLECTION,-,3:array_length_min,-,2,255,-,-,-,true,Annotation[],,"
        );
        Path evidence = temp.resolve("evidence.csv");

        try (TestDataRuntime runtime = runtime(instruction, evidence)) {
            runtime.getContainerSize("C1", "items");
            runtime.getContainerSize("C1", "items");
        }

        List<String> rows = Files.readAllLines(evidence, StandardCharsets.UTF_8);
        assertEquals(2, rows.size());
        assertTrue(rows.get(1).contains(",-1,VALUE,,2,GENERATE,"));
    }

    @Test
    void getValueAfterContainerSizeFails() throws Exception {
        Path instruction = writeInstruction(
                "C1,items,target-1,TARGET,COLLECTION,-,-,-,1,255,-,-,-,false,List<String>,,",
                "C1,items[],target-1,NORMAL,STRING,-,-,-,1,255,-,-,-,false,String,,"
        );

        try (TestDataRuntime runtime = runtime(instruction, null)) {
            assertEquals(3, runtime.getContainerSize("C1", "items").value());
            assertThrows(IllegalStateException.class, () -> runtime.getValue("C1", "items", List.class));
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

    private Path writeInstruction(String... rows) throws Exception {
        Path path = temp.resolve("instruction-" + System.nanoTime() + ".csv");
        Files.writeString(path,
                TestDataRuntimeTest.HEADER + "\n" + String.join("\n", rows) + "\n",
                StandardCharsets.UTF_8);
        return path;
    }
}
