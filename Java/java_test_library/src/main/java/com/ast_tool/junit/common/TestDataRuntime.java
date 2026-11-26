package com.ast_tool.junit.common;

import com.ast_tool.junit.common.container.ContainerFactory;
import com.ast_tool.junit.common.container.ContainerSizeResolver;
import com.ast_tool.junit.common.container.JavaReferenceTypeResolver;
import com.ast_tool.junit.common.converter.RuntimeValueConverter;
import com.ast_tool.junit.common.evidence.TestDataEvidenceRecorder;
import com.ast_tool.junit.common.file.FileConverter;
import com.ast_tool.junit.common.file.FilePlan;
import com.ast_tool.junit.common.file.FileValueGenerator;
import com.ast_tool.junit.common.file.SafetyValve;
import com.ast_tool.junit.common.generator.MirrorValueResolver;
import com.ast_tool.junit.common.model.FileBlockedException;
import com.ast_tool.junit.common.model.GeneratedValue;
import com.ast_tool.junit.common.model.TestDataEvidence;
import com.ast_tool.junit.common.model.TestDataEvidenceKey;
import com.ast_tool.junit.common.model.TestDataInstruction;
import com.ast_tool.junit.common.model.TestDataKey;
import com.ast_tool.junit.common.model.TestDataMode;
import com.ast_tool.junit.common.model.UnrepresentableReason;
import com.ast_tool.junit.common.model.UnrepresentableValueException;
import com.ast_tool.junit.common.model.ValueState;
import com.ast_tool.junit.common.reader.TestDataCsvReader;
import com.ast_tool.junit.common.reader.TestDataReplayReader;

import java.math.BigDecimal;
import java.nio.file.Path;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.format.DateTimeParseException;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.Objects;

/**
 * Converts test_data_instruction.csv rows into Java values, records Evidence and supports Replay.
 *
 * <p>Generation is split into two steps:
 * <ol>
 *   <li>build: create the raw value (and the child structure of containers) from the Mirror IDs
 *       or from Evidence (REPLAY). Element indexes are assigned here, once per CaseNo + dataId.</li>
 *   <li>materialize: convert the raw value into the requested Java type.</li>
 * </ol>
 * A second request for the same CaseNo + dataId reuses the raw value of the first request
 * (no new element indexes, no new Evidence rows) and returns a newly created Java object.
 *
 * <p>Values that cannot be created or passed as the requested type are returned as
 * {@link TestValue.State#UNREPRESENTABLE}. Unknown Mirror IDs, missing instructions and
 * missing Replay data are defects of the runtime or the instruction and are thrown.
 */
public final class TestDataRuntime implements AutoCloseable {

    private final TestDataMode mode;
    private final Map<TestDataKey, TestDataInstruction> instructions;
    private final Map<TestDataEvidenceKey, TestDataEvidence> replay;
    private final MirrorValueResolver resolver;
    private final RuntimeValueConverter converter;
    private final TestDataEvidenceRecorder recorder;
    private final ContainerSizeResolver containerSizes;
    private final ContainerFactory containerFactory;
    private final JavaReferenceTypeResolver javaTypes;
    private final FileValueGenerator fileGenerator;
    private final FileConverter fileConverter;
    private final Path fileDir;
    private final java.util.concurrent.atomic.AtomicInteger fileCounter = new java.util.concurrent.atomic.AtomicInteger();

    /**
     * Occurrence index is scoped by CaseNo + dataId.
     * Root/scalar direct getValue rows use -1; repeated child instances use 0..N.
     */
    private final Map<TestDataKey, Integer> occurrenceCounters = new HashMap<>();

    /** Raw values already built, per requested root CaseNo + dataId. */
    private final Map<TestDataKey, RawNode> built = new HashMap<>();

    private TestDataRuntime(Builder builder) {
        this.mode = Objects.requireNonNull(builder.mode, "mode");
        this.instructions = new TestDataCsvReader().read(
                Objects.requireNonNull(builder.instructionCsv, "instructionCsv")
        );
        this.replay = mode == TestDataMode.REPLAY
                ? new TestDataReplayReader().read(
                        Objects.requireNonNull(builder.replayInputCsv, "replayInputCsv")
                )
                : Map.of();
        this.recorder = builder.evidenceOutputCsv == null
                ? null
                : new TestDataEvidenceRecorder(builder.evidenceOutputCsv);
        this.resolver = new MirrorValueResolver();
        this.converter = new RuntimeValueConverter();
        this.containerSizes = new ContainerSizeResolver();
        this.containerFactory = new ContainerFactory();
        this.javaTypes = new JavaReferenceTypeResolver();
        SafetyValve valve = builder.safetyValve == null
                ? SafetyValve.fromSystemProperties()
                : builder.safetyValve;
        this.fileGenerator = new FileValueGenerator(valve);
        this.fileConverter = new FileConverter();
        this.fileDir = builder.fileDir != null
                ? builder.fileDir
                : (builder.evidenceOutputCsv != null
                        ? builder.evidenceOutputCsv.toAbsolutePath().getParent().resolve("generated-files")
                        : Path.of(System.getProperty("java.io.tmpdir"), "mirror-generated-files"));
    }

    public static Builder builder() {
        return new Builder();
    }

    public static TestDataRuntime fromSystemProperties() {
        String instruction = requiredProperty("testDataFile");
        String evidence = System.getProperty("testDataEvidenceFile");
        String replay = System.getProperty("testDataReplayFile");
        TestDataMode mode = TestDataMode.from(System.getProperty("testDataMode"));

        Builder builder = builder()
                .instructionCsv(Path.of(instruction))
                .mode(mode);

        if (evidence != null && !evidence.isBlank()) {
            builder.evidenceOutputCsv(Path.of(evidence));
        }
        if (replay != null && !replay.isBlank()) {
            builder.replayInputCsv(Path.of(replay));
        }
        String fileDir = System.getProperty("testDataFileDir");
        if (fileDir != null && !fileDir.isBlank()) {
            builder.fileDir(Path.of(fileDir));
        }
        builder.safetyValve(SafetyValve.fromSystemProperties());

        return builder.build();
    }

    /**
     * Returns the value for CaseNo + dataId as the requested Java type, together with its state.
     * When the state is UNREPRESENTABLE, the test code decides what to do (for example, skip the test).
     */
    public synchronized <T> TestValue<T> getValue(String caseNo, String dataId, Class<T> type) {
        Objects.requireNonNull(type, "type");
        TestDataInstruction instruction = requireInstruction(caseNo, dataId);

        RawNode root = built.get(instruction.key());
        boolean first = root == null;
        if (first) {
            root = build(instruction, -1);
            built.put(instruction.key(), root);
        } else if (root.sizeOnly) {
            throw new IllegalStateException(
                    "getValue cannot be used after getContainerSize (the elements were not built): "
                            + instruction.key()
            );
        }

        TestValue<T> result = materializeRoot(root, type);

        if (first && recorder != null) {
            record(root);
        }
        return result;
    }

    /**
     * Returns only the number of elements of a container (COLLECTION / SET / MAP) for CaseNo + dataId.
     * The child instructions ({@code []}, {@code {key}}, {@code {value}}) are not read, so this can be used
     * for containers whose elements the generated test code creates itself.
     *
     * <ul>
     *   <li>VALUE: the number of elements (1 or more)</li>
     *   <li>EMPTY: 0</li>
     *   <li>NULL: the container itself is null (the value is null)</li>
     *   <li>UNREPRESENTABLE: the size cannot be decided (for example, an undefined boundary)</li>
     * </ul>
     * The size follows the same rules as {@link #getValue(String, String, Class)}. Evidence records the
     * container row only. When getValue was already called for the same key, its size is returned;
     * calling getValue after this method fails, because the elements were not built.
     */
    public synchronized TestValue<Integer> getContainerSize(String caseNo, String dataId) {
        TestDataInstruction instruction = requireInstruction(caseNo, dataId);
        if (!isContainer(instruction)) {
            throw new IllegalStateException(
                    "getContainerSize requires COLLECTION / SET / MAP: " + instruction.key()
            );
        }

        RawNode root = built.get(instruction.key());
        boolean first = root == null;
        if (first) {
            root = buildContainer(instruction, -1, false);
            root.sizeOnly = true;
            built.put(instruction.key(), root);
            if (recorder != null) {
                record(root);
            }
        }

        if (root.reason != null) {
            return TestValue.unrepresentable(root.reason, root.detail);
        }
        if (root.conversionFailure != null) {
            return TestValue.unrepresentable(root.conversionFailure.reason(), root.conversionFailure.detail());
        }
        return switch (root.state) {
            case NULL, NO_VALUE -> TestValue.usable(TestValue.State.NULL, null);
            case EMPTY -> TestValue.usable(TestValue.State.EMPTY, 0);
            case VALUE -> TestValue.usable(TestValue.State.VALUE, root.actualLength);
            case UNREPRESENTABLE, BLOCKED -> throw new IllegalStateException(
                    "Container size has no reason for " + root.state + ": " + instruction.key()
            );
        };
    }

    public TestDataInstruction getInstruction(String caseNo, String dataId) {
        return requireInstruction(caseNo, dataId);
    }

    public TestDataMode mode() {
        return mode;
    }

    // ------------------------------------------------------------------
    // build: raw values
    // ------------------------------------------------------------------

    private RawNode build(TestDataInstruction instruction, int elementIndex) {
        if (isFile(instruction)) {
            return buildFile(instruction, elementIndex);
        }
        if (isContainer(instruction)) {
            return buildContainer(instruction, elementIndex, true);
        }
        return buildScalar(instruction, elementIndex, false, 0);
    }

    private RawNode buildFile(TestDataInstruction instruction, int elementIndex) {
        RawNode node = new RawNode(instruction, elementIndex, false);
        node.file = true;

        if (mode == TestDataMode.REPLAY) {
            TestDataEvidence evidence = requireReplay(instruction, elementIndex);
            switch (evidence.valueState()) {
                case NULL -> node.state = ValueState.NULL;
                case BLOCKED -> {
                    node.state = ValueState.BLOCKED;
                    node.detail = stripReason(evidence.reason());
                }
                case UNREPRESENTABLE -> node.markUnrepresentable(reasonOf(evidence));
                case VALUE -> {
                    node.state = ValueState.VALUE;
                    node.writtenPath = evidence.actualValue();
                    node.actualLength = evidence.actualLength();
                }
                case EMPTY, NO_VALUE -> throw new IllegalStateException(
                        "File replay cannot use " + evidence.valueState() + ": " + evidence.key()
                );
            }
            return node;
        }

        if (fileGenerator.isNull(instruction)) {
            node.state = ValueState.NULL;
            return node;
        }
        try {
            node.filePlan = fileGenerator.plan(instruction);
            node.state = ValueState.VALUE;
            node.actualLength = node.filePlan.content().length;
        } catch (FileBlockedException e) {
            node.state = ValueState.BLOCKED;
            node.detail = e.getMessage();
        } catch (UnrepresentableValueException e) {
            node.markUnrepresentable(e);
        }
        return node;
    }

    private RawNode buildContainer(TestDataInstruction instruction, int elementIndex, boolean withChildren) {
        RawNode node = new RawNode(instruction, elementIndex, true);

        if (mode == TestDataMode.REPLAY) {
            TestDataEvidence evidence = requireReplay(instruction, elementIndex);
            switch (evidence.valueState()) {
                case NULL -> {
                    node.state = ValueState.NULL;
                    node.actualLength = -1;
                    return node;
                }
                case EMPTY -> {
                    node.state = ValueState.EMPTY;
                    node.actualLength = 0;
                    return node;
                }
                case UNREPRESENTABLE -> {
                    node.markUnrepresentable(reasonOf(evidence));
                    return node;
                }
                case NO_VALUE -> throw new IllegalStateException(
                        "Container replay cannot use NO_VALUE: " + evidence.key()
                );
                case VALUE -> {
                    if (evidence.actualLength() < 0) {
                        throw new IllegalStateException(
                                "Replay container VALUE requires actualLength >= 0: " + evidence.key()
                        );
                    }
                    node.state = ValueState.VALUE;
                    node.actualLength = evidence.actualLength();
                }
            }
        } else {
            int size;
            try {
                size = containerSizes.resolve(instruction);
            } catch (UnrepresentableValueException e) {
                node.markUnrepresentable(e);
                return node;
            }
            if (size == -1) {
                node.state = ValueState.NULL;
                node.actualLength = -1;
                return node;
            }
            node.state = size == 0 ? ValueState.EMPTY : ValueState.VALUE;
            node.actualLength = size;
            if (size == 0) {
                return node;
            }
        }

        if (withChildren) {
            buildChildren(node);
        }
        return node;
    }

    private void buildChildren(RawNode node) {
        TestDataInstruction root = node.instruction;
        int size = node.actualLength;

        if ("MAP".equalsIgnoreCase(root.convModel())) {
            TestDataInstruction keyInstruction = requireInstruction(root.caseNo(), root.dataId() + "{key}");
            TestDataInstruction valueInstruction = requireInstruction(root.caseNo(), root.dataId() + "{value}");
            for (int i = 0; i < size; i++) {
                int keyIndex = nextOccurrence(keyInstruction.key());
                int valueIndex = nextOccurrence(valueInstruction.key());
                node.keys.add(buildChild(keyInstruction, keyIndex, true, i));
                node.values.add(buildChild(valueInstruction, valueIndex, false, i));
            }
            return;
        }

        TestDataInstruction child = requireInstruction(root.caseNo(), root.dataId() + "[]");
        boolean uniqueRequired = "SET".equalsIgnoreCase(root.convModel());
        for (int i = 0; i < size; i++) {
            int childIndex = nextOccurrence(child.key());
            node.children.add(buildChild(child, childIndex, uniqueRequired, i));
        }
    }

    private RawNode buildChild(
            TestDataInstruction instruction,
            int elementIndex,
            boolean uniqueRequired,
            int siblingIndex
    ) {
        if (isContainer(instruction)) {
            if (uniqueRequired) {
                throw new IllegalStateException(
                        "Unique container/object child generation is not supported: " + instruction.key()
                );
            }
            return buildContainer(instruction, elementIndex, true);
        }
        return buildScalar(instruction, elementIndex, uniqueRequired, siblingIndex);
    }

    private RawNode buildScalar(
            TestDataInstruction instruction,
            int elementIndex,
            boolean uniqueRequired,
            int siblingIndex
    ) {
        RawNode node = new RawNode(instruction, elementIndex, false);

        if (mode == TestDataMode.REPLAY) {
            TestDataEvidence evidence = requireReplay(instruction, elementIndex);
            if (evidence.valueState() == ValueState.UNREPRESENTABLE) {
                node.markUnrepresentable(reasonOf(evidence));
                node.serialized = evidence.actualValue() == null ? "" : evidence.actualValue();
                return node;
            }
            node.state = evidence.valueState();
            node.serialized = evidence.actualValue() == null ? "" : evidence.actualValue();
            node.actualLength = evidence.actualLength();
            return node;
        }

        try {
            GeneratedValue generated = resolver.resolve(instruction);
            if (uniqueRequired) {
                generated = makeUnique(instruction, generated, siblingIndex);
            }
            node.state = generated.state();
            node.serialized = generated.serializedValue();
            node.actualLength = generated.actualLength();
        } catch (UnrepresentableValueException e) {
            node.markUnrepresentable(e);
        }
        return node;
    }

    // ------------------------------------------------------------------
    // materialize: Java values
    // ------------------------------------------------------------------

    private <T> TestValue<T> materializeRoot(RawNode root, Class<T> type) {
        if (root.file) {
            if (root.state == ValueState.NULL) {
                return TestValue.usable(TestValue.State.NULL, null);
            }
            if (root.state == ValueState.BLOCKED) {
                return TestValue.blocked(root.detail);
            }
            if (root.reason != null) {
                return TestValue.unrepresentable(root.reason, root.detail);
            }
            try {
                @SuppressWarnings("unchecked")
                T typed = (T) materializeFile(root, type);
                return TestValue.usable(TestValue.State.VALUE, typed);
            } catch (UnrepresentableValueException e) {
                return TestValue.unrepresentable(e.reason(), e.detail());
            }
        }
        try {
            Object value = root.container
                    ? containerFactory.cast(materialize(root, Object.class), type)
                    : materialize(root, type);
            @SuppressWarnings("unchecked")
            T typed = (T) value;
            return TestValue.usable(stateOf(root), typed);
        } catch (UnrepresentableValueException e) {
            return TestValue.unrepresentable(e.reason(), e.detail());
        }
    }

    private Object materializeFile(RawNode root, Class<?> type) {
        byte[] bytes;
        String logicalName;
        String contentType;
        Path path;
        if (mode == TestDataMode.REPLAY) {
            path = Path.of(root.writtenPath);
            if (!java.nio.file.Files.exists(path)) {
                throw new IllegalStateException(
                        "Replay file not found. Generation fallback is forbidden: " + root.writtenPath
                );
            }
            try {
                bytes = java.nio.file.Files.readAllBytes(path);
            } catch (java.io.IOException e) {
                throw new IllegalStateException("Failed to read replay file: " + path, e);
            }
            logicalName = path.getFileName().toString();
            contentType = "application/octet-stream";
        } else {
            FilePlan plan = root.filePlan;
            if (root.writtenPath == null) {
                path = writeFile(root, plan);
                root.writtenPath = path.toAbsolutePath().toString();
            } else {
                path = Path.of(root.writtenPath);
            }
            bytes = plan.content();
            logicalName = plan.fileName();
            contentType = plan.contentType();
        }
        return fileConverter.convert(type, path, logicalName, contentType, bytes);
    }

    private Path writeFile(RawNode root, FilePlan plan) {
        try {
            java.nio.file.Files.createDirectories(fileDir);
            String suffix = suffixOf(plan.fileName());
            Path path = fileDir.resolve(
                    "f" + fileCounter.incrementAndGet() + suffix
            );
            java.nio.file.Files.write(path, plan.content());
            path.toFile().deleteOnExit();
            return path;
        } catch (java.io.IOException e) {
            throw new IllegalStateException("Failed to write generated file for " + root.instruction.key(), e);
        }
    }

    private static String suffixOf(String fileName) {
        int dot = fileName.lastIndexOf('.');
        return dot >= 0 ? fileName.substring(dot) : ".bin";
    }

    private static String stripReason(String reason) {
        return reason == null ? "" : reason;
    }

    private Object materialize(RawNode node, Class<?> type) {
        if (node.reason != null) {
            UnrepresentableValueException e = new UnrepresentableValueException(node.reason, node.detail);
            e.markAttached();
            throw e;
        }
        try {
            if (!node.container) {
                return converter.convert(node.state, node.serialized, type);
            }
            if (node.state == ValueState.NULL) {
                return null;
            }
            if ("MAP".equalsIgnoreCase(node.instruction.convModel())) {
                List<Object> keys = new ArrayList<>(node.keys.size());
                List<Object> values = new ArrayList<>(node.values.size());
                for (RawNode key : node.keys) {
                    keys.add(materialize(key, elementClass(key)));
                }
                for (RawNode value : node.values) {
                    values.add(materialize(value, elementClass(value)));
                }
                return containerFactory.createMap(node.instruction.referenceType(), keys, values);
            }
            List<Object> values = new ArrayList<>(node.children.size());
            for (RawNode child : node.children) {
                values.add(materialize(child, elementClass(child)));
            }
            return containerFactory.createCollection(
                    node.instruction.convModel(),
                    node.instruction.referenceType(),
                    values
            );
        } catch (UnrepresentableValueException e) {
            if (!e.isAttached()) {
                node.conversionFailure = e;
                e.markAttached();
            }
            throw e;
        }
    }

    private Class<?> elementClass(RawNode node) {
        return node.container
                ? Object.class
                : javaTypes.resolveScalarClass(node.instruction.referenceType());
    }

    private static TestValue.State stateOf(RawNode root) {
        return switch (root.state) {
            case NULL, NO_VALUE -> TestValue.State.NULL;
            case EMPTY -> TestValue.State.EMPTY;
            case VALUE -> TestValue.State.VALUE;
            case UNREPRESENTABLE, BLOCKED -> throw new IllegalStateException(
                    "Non-usable root reached materialization: " + root.instruction.key()
            );
        };
    }

    // ------------------------------------------------------------------
    // Evidence
    // ------------------------------------------------------------------

    private void record(RawNode node) {
        ValueState state = node.state;
        String reason = "";
        String actualValue = node.container ? "" : node.serialized;
        if (node.reason != null) {
            state = ValueState.UNREPRESENTABLE;
            reason = node.reason.name() + ": " + node.detail;
        } else if (node.conversionFailure != null) {
            state = ValueState.UNREPRESENTABLE;
            reason = node.conversionFailure.reason().name() + ": " + node.conversionFailure.detail();
        } else if (node.file) {
            if (node.state == ValueState.BLOCKED) {
                reason = node.detail;
                actualValue = "";
            } else {
                actualValue = node.writtenPath == null ? "" : node.writtenPath;
            }
        }
        recorder.record(node.instruction, node.elementIndex, state, actualValue, node.actualLength, mode, reason);

        for (RawNode child : node.children) {
            record(child);
        }
        for (int i = 0; i < node.keys.size(); i++) {
            record(node.keys.get(i));
            record(node.values.get(i));
        }
    }

    private static UnrepresentableValueException reasonOf(TestDataEvidence evidence) {
        String raw = evidence.reason() == null ? "" : evidence.reason().trim();
        int colon = raw.indexOf(':');
        String code = colon >= 0 ? raw.substring(0, colon).trim() : raw;
        String detail = colon >= 0 ? raw.substring(colon + 1).trim() : "";
        try {
            return new UnrepresentableValueException(UnrepresentableReason.valueOf(code), detail);
        } catch (IllegalArgumentException e) {
            throw new IllegalStateException(
                    "Replay UNREPRESENTABLE row has no valid reason: " + evidence.key(), e
            );
        }
    }

    // ------------------------------------------------------------------
    // helpers
    // ------------------------------------------------------------------

    private TestDataEvidence requireReplay(TestDataInstruction instruction, int elementIndex) {
        TestDataEvidenceKey key = new TestDataEvidenceKey(
                instruction.caseNo(), instruction.dataId(), elementIndex
        );
        TestDataEvidence evidence = replay.get(key);
        if (evidence == null) {
            throw new IllegalStateException(
                    "Replay data not found. Generation fallback is forbidden: " + key
            );
        }
        return evidence;
    }

    private GeneratedValue makeUnique(
            TestDataInstruction instruction,
            GeneratedValue value,
            int siblingIndex
    ) {
        if (siblingIndex == 0 || value.state() != ValueState.VALUE) {
            return value;
        }

        String conv = instruction.convModel().toUpperCase();
        String raw = value.serializedValue();
        try {
            return switch (conv) {
                case "STRING" -> GeneratedValue.value(raw + "_" + siblingIndex);
                case "CHAR" -> GeneratedValue.value(String.valueOf((char) ('A' + siblingIndex)));
                case "NUMBER", "DECIMAL" -> GeneratedValue.value(
                        new BigDecimal(raw).add(BigDecimal.valueOf(siblingIndex)).stripTrailingZeros().toPlainString()
                );
                case "DATE" -> GeneratedValue.value(
                        LocalDate.parse(raw).plusDays(siblingIndex).toString()
                );
                case "DATETIME" -> GeneratedValue.value(
                        LocalDateTime.parse(raw).plusSeconds(siblingIndex).toString()
                );
                case "ENUM" -> uniqueEnum(instruction, siblingIndex);
                default -> throw new IllegalStateException(
                        "Cannot deterministically create unique value for convModel="
                                + instruction.convModel() + ": " + instruction.key()
                );
            };
        } catch (NumberFormatException | DateTimeParseException e) {
            throw new UnrepresentableValueException(
                    UnrepresentableReason.NOT_CONVERTIBLE,
                    "'" + raw + "' cannot be made unique as " + instruction.convModel(),
                    e
            );
        }
    }

    private GeneratedValue uniqueEnum(TestDataInstruction instruction, int siblingIndex) {
        if (instruction.referenceValues().size() <= siblingIndex) {
            throw new IllegalStateException(
                    "Not enough unique ENUM referenceValues for container: " + instruction.key()
            );
        }
        return GeneratedValue.value(instruction.referenceValues().get(siblingIndex));
    }

    private int nextOccurrence(TestDataKey key) {
        int next = occurrenceCounters.getOrDefault(key, 0);
        occurrenceCounters.put(key, next + 1);
        return next;
    }

    private TestDataInstruction requireInstruction(String caseNo, String dataId) {
        TestDataKey key = new TestDataKey(caseNo, dataId);
        TestDataInstruction instruction = instructions.get(key);
        if (instruction == null) {
            throw new IllegalStateException("Instruction not found: " + key);
        }
        return instruction;
    }

    private static boolean isContainer(TestDataInstruction instruction) {
        String conv = instruction.convModel().toUpperCase();
        return "COLLECTION".equals(conv) || "SET".equals(conv) || "MAP".equals(conv);
    }

    private static boolean isFile(TestDataInstruction instruction) {
        return "FILE".equalsIgnoreCase(instruction.convModel());
    }

    @Override
    public void close() {
        // Recorder appends synchronously and owns no persistent stream.
    }

    private static String requiredProperty(String name) {
        String value = System.getProperty(name);
        if (value == null || value.isBlank()) {
            throw new IllegalStateException("Required system property is missing: " + name);
        }
        return value;
    }

    /** A raw value and, for containers, its children. */
    private static final class RawNode {
        private final TestDataInstruction instruction;
        private final int elementIndex;
        private final boolean container;

        /** Built by getContainerSize: the size only, without children. */
        private boolean sizeOnly;
        private ValueState state;
        private String serialized = "";
        private int actualLength = -1;

        /** FILE values. */
        private boolean file;
        private FilePlan filePlan;
        private String writtenPath;

        /** Set when the value could not be created (generation or Replay). */
        private UnrepresentableReason reason;
        private String detail = "";

        /** Set when the value could not be converted to the type of the first request. */
        private UnrepresentableValueException conversionFailure;

        private final List<RawNode> children = new ArrayList<>();
        private final List<RawNode> keys = new ArrayList<>();
        private final List<RawNode> values = new ArrayList<>();

        private RawNode(TestDataInstruction instruction, int elementIndex, boolean container) {
            this.instruction = instruction;
            this.elementIndex = elementIndex;
            this.container = container;
        }

        private void markUnrepresentable(UnrepresentableValueException e) {
            this.state = ValueState.UNREPRESENTABLE;
            this.reason = e.reason();
            this.detail = e.detail();
            this.actualLength = -1;
        }
    }

    public static final class Builder {
        private Path instructionCsv;
        private Path evidenceOutputCsv;
        private Path replayInputCsv;
        private Path fileDir;
        private SafetyValve safetyValve;
        private TestDataMode mode = TestDataMode.GENERATE;

        private Builder() {
        }

        public Builder fileDir(Path value) {
            this.fileDir = value;
            return this;
        }

        public Builder safetyValve(SafetyValve value) {
            this.safetyValve = value;
            return this;
        }

        public Builder instructionCsv(Path value) {
            this.instructionCsv = value;
            return this;
        }

        public Builder evidenceOutputCsv(Path value) {
            this.evidenceOutputCsv = value;
            return this;
        }

        public Builder replayInputCsv(Path value) {
            this.replayInputCsv = value;
            return this;
        }

        public Builder mode(TestDataMode value) {
            this.mode = value;
            return this;
        }

        public TestDataRuntime build() {
            return new TestDataRuntime(this);
        }
    }
}
