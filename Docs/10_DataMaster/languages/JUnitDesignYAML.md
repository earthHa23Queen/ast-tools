```yaml

# ==============================================================================
# Architecture Definition: JUnit OOM + TestDataRuntime
# Version: 3.0.0
# Purpose:
#   Generate a complete, compilable, executable JUnit 5 test implementation set
#   and an oracle inspection result, from the validated test specification,
#   deterministic SQLite outputs, Cleaner outputs, project information and
#   the target project build context. Source code is not provided.
# ==============================================================================

architecture_profile:
  framework: "junit5"
  target_language: "Java"
  design_pattern_name: "Operation Object Model (OOM)"
  generation_scope: "complete_junit_test_implementation_and_oracle_inspection"
  core_philosophy:
    - "Generate the complete JUnit test-side implementation, not only Scenario classes."
    - "Wrapper and Scenario are separate responsibilities."
    - "All CaseNo values of the test specification must be represented."
    - "One CaseNo represents one JUnit test case."
    - "CaseNo is used directly as the JUnit test display name."
    - "The generated code must compile and execute in the target project."
    - "Source code is not provided. Cleaner outputs are the authority for the code structure."
    - "Test values are not invented by generated JUnit code; they are obtained through TestDataRuntime."
    - "Project-specific DTO/Object construction remains in generated test-side code."
    - "SQLite output is treated as deterministic instruction, not as advisory information."
    - "The current runtime contract (section 3) is authoritative over older examples."

# ------------------------------------------------------------------------------
# 1. Generated Artifact Scope
# ------------------------------------------------------------------------------

generated_artifacts:
  required:
    - kind: "wrapper"
      description: "One Wrapper per SUT class required by the generated scenarios."
    - kind: "scenario"
      description: "JUnit 5 executable tests covering every CaseNo."
    - kind: "oracle_inspection_csv"
      description: >
        The result of inspecting the oracle of the cases whose 要不要 is 不明.
        The columns and rules are defined by the generation prompt.
  conditional:
    - kind: "fixture"
      description: "Generated when setup/teardown, runtime lifecycle, shared mocks or extensions are required."
    - kind: "utility"
      description: "Generated when common test-side construction or assertion logic is needed."
    - kind: "constant"
      description: "Generated when project/test constants are required."
    - kind: "data_provider"
      description: "Generated when reusable providers are required by the selected scenario structure."
  completion_rule: >
    The result is complete only when all generated Java sources compile together in the
    target project and the oracle inspection CSV covers every inspected case.

# ------------------------------------------------------------------------------
# 2. Input Authority / Ownership
# ------------------------------------------------------------------------------

input_authority:
  test_specification:
    file: "test_spec_validation.csv"
    role: "Defines what each test case means and what must be verified."
    authoritative_for:
      - "CaseNo"
      - "test case meaning, operation, verification and expected result"
      - "Observation / Expected / FailureDiscrimination (oracle viewpoints as master IDs)"
      - "要不要: 要 = every judgment is decided by SQL; 不明 = contains judgments written by AI"
      - "generatorTarget / generatorRule"

  validation_results:
    files:
      - "test_spec_validation_ng.csv"
      - "test_spec_oracle_override.csv"
    role: >
      Show which cases failed the mechanical checks and which oracle values SQL replaced,
      added, removed or corrected. Used when inspecting the oracle.

  test_data_instruction:
    file: "test_data_instruction.csv"
    role: "Defines which runtime values are required for each CaseNo."
    authoritative_for:
      - "dataId"
      - "dataRole"
      - "convModel"
      - "mirrorX / mirrorY / mirrorZ"
      - "validationMin / validationMax"
      - "validationMinInclusive / validationMaxInclusive / validationFraction"
      - "nullable"
      - "referenceType"
      - "fixedValue"
      - "referenceValues"

  test_data_container_no_child:
    file: "test_data_container_no_child.csv"
    role: >
      Lists the containers (CaseNo + dataId) whose element rows are not output, because the
      element type cannot be created by the runtime (DTO / interface / type variable and so on).
    authoritative_for:
      - "which containers use getContainerSize instead of getValue"
      - "missingChild / childState"

  cleaner_outputs:
    files:
      - "source_file_level_cleaner.csv"
      - "method_level_cleaner.csv"
      - "field_level_cleaner.csv"
      - "type_level_cleaner.csv"
      - "object_level_cleaner.csv"
    role: "Defines the actual structure of the production code."
    authoritative_for:
      - "package / class names / imports"
      - "method signatures / constructors / return types"
      - "fields / annotations"
      - "inheritance / implemented interfaces"
      - "type structure of arguments and fields"
    rule: >
      The control structure, catch blocks and constants in the Cleaner outputs show where a
      defect can appear. They are not a source of expected values (self-reference).

  target_and_collaborators:
    files:
      - "ai_target.csv"
      - "ai_collaborator.csv"
    role: >
      ai_target.csv lists the test targets with Javadoc (role).
      ai_collaborator.csv lists the dependencies to be mocked.

  oracle_masters:
    files:
      - "oracle_vocabulary.csv"
      - "oracle_observation_relation.csv"
      - "oracle_stub_pattern.csv"
    role: "Define the vocabulary of oracle viewpoints and the response patterns of stubs."

  project_information:
    directory: "project/"
    role: "Business logic evidence (README and files specified by the user)."

  project_build_context:
    directory: "environment/"
    role: "Build files of the target project (pom.xml, build.gradle and so on)."
    authoritative_for:
      - "Java version"
      - "dependencies of the target project"
      - "package/import availability"

  runtime_contract:
    role: "Defines how generated test code obtains values and creates mocks (sections 3 and 4)."

# ------------------------------------------------------------------------------
# 3. TestDataRuntime Contract
# ------------------------------------------------------------------------------

test_data_runtime:
  purpose: >
    Convert test_data_instruction.csv rows into executable Java values while recording
    execution evidence and supporting replay. Evidence and replay are handled by the runtime;
    generated code does not write evidence.

  construction:
    method: "TestDataRuntime.fromSystemProperties()"
    system_properties:
      required:
        - "testDataFile"
      optional:
        - "testDataEvidenceFile"
        - "testDataReplayFile"
        - "testDataMode (generate / replay)"
        - "testDataFileDir"
    lifecycle: "Create once in a fixture and close after all tests."

  public_usage:
    primary_method: "TestValue<T> getValue(caseNo, dataId, Class<T>)"
    container_size_method: >
      TestValue<Integer> getContainerSize(caseNo, dataId) — only for the containers listed in
      test_data_container_no_child.csv. VALUE = number of elements, EMPTY = 0, NULL = the container is null.
      Do not call getValue for the same CaseNo + dataId.
    key: "CaseNo + dataId"
    repeated_call: "The same CaseNo + dataId returns the same value as the first call."

  value_state:
    states:
      VALUE: "usable"
      NULL: "usable; means intentionally pass null"
      EMPTY: "usable"
      UNREPRESENTABLE: "the value cannot be created or passed as the requested Java type"
      BLOCKED: "a security-sensitive file was not created because it was not permitted"
    rules:
      - "Obtain every value before the oracle (outside assertThrows and similar)."
      - "When isUsable() is false, skip the test with the state and detail as the reason (JUnit Assumptions)."
      - "Do not call value() when isUsable() is false; it throws."
      - "Do not treat UNREPRESENTABLE or BLOCKED as PASS."

  supported_models:
    scalar:
      - "STRING"
      - "CHAR"
      - "NUMBER"
      - "DECIMAL"
      - "BOOLEAN"
      - "DATE"
      - "DATETIME"
      - "ENUM"
    containers:
      - "COLLECTION"
      - "SET"
      - "MAP"
    file:
      - "FILE (java.io.File / java.nio.file.Path / MultipartFile)"

  container_children:
    sequence_child_suffix: "[]"
    map_key_suffix: "{key}"
    map_value_suffix: "{value}"

  container_cardinality:
    rule: "Decided by the runtime from mirrorY (array_length_*) and validationMin/Max. Do not calculate it in generated code."
    containers_without_element_rows: >
      For the containers listed in test_data_container_no_child.csv, obtain the size with getContainerSize
      and create the elements in generated code: a DTO element is assembled like other DTOs (field values from
      getValue of the "name[].field" rows when they exist); an interface or abstract class element is
      StrictMocks.mock(elementType, "name[i]"); any other type that cannot be assembled throws an exception
      with the reason inside the assembly helper.

  project_object_boundary:
    runtime_does_not_construct:
      - "project-specific DTO graphs"
      - "project-specific arbitrary Object graphs"
    generated_test_code_must_handle:
      - "constructors"
      - "setters"
      - "builders"
      - "factories"
      - "project-specific object graph assembly"
      - "elements of the containers listed in test_data_container_no_child.csv"
      - "SUT invocation"

  mirror_rule: >
    Generated JUnit code must not calculate Mirror X/Y/Z concrete values.

# ------------------------------------------------------------------------------
# 4. Mock Contract
# ------------------------------------------------------------------------------

mock:
  creation: "StrictMocks.mock(Class) / StrictMocks.mock(Class, String)"
  stubbing:
    allowed:
      - "doReturn(x).when(mock).method(args)"
      - "doThrow(e).when(mock).method(args)"
      - "doAnswer(a).when(mock).method(args)"
      - "doNothing().when(mock).method(args)"
    forbidden:
      - "when(mock.method(args)).thenReturn(x)"
    reason: >
      An unstubbed call throws UnstubbedCallError. The call inside when(...) is an unstubbed
      call. Methods without a return value also need doNothing(). A call with different
      arguments is an unstubbed call.
  verification: "verify(mock).method(args) can be used as usual."
  unstubbed_call_error:
    rule: "Do not catch UnstubbedCallError. It reports a missing stub as a test error."

# ------------------------------------------------------------------------------
# 5. JUnit OOM Structure
# ------------------------------------------------------------------------------

structure_definition:
  root: "src/test/java/{base_package}/"
  unit_layer:
    wrappers:
      path: "unit/wrappers/"
      role: "Operation wrappers for SUT classes."
    scenarios:
      path: "unit/scenarios/"
      role: "Executable JUnit 5 scenarios."
  shared_layer:
    utils:
      path: "utils/"
    fixtures:
      path: "fixtures/"
    constants:
      path: "constants/"

# ------------------------------------------------------------------------------
# 6. Wrapper Rules
# ------------------------------------------------------------------------------

wrapper:
  mapping:
    rule: "One Wrapper class per one SUT class."
  purpose:
    - "Hide SUT construction and dependency injection."
    - "Expose the operations needed by all generated scenarios."
    - "Keep Scenario methods focused on execution flow."
  generation_scope_rule: >
    The Wrapper set must contain every operation required by the generated Scenario set.
  typing:
    default_argument_type: "Object"
    rule: "Convert to the SUT type inside the Wrapper."
  return_value:
    rule: >
      Return the value returned by the SUT as it is. A void operation returns void.
  exceptions:
    rule: >
      Do not catch exceptions thrown by the SUT. Let them propagate so that the scenario can
      use assertThrows / assertDoesNotThrow on the Wrapper call.
  access:
    rule: >
      Expose the SUT instance and the created mocks (for example sut(), mock accessors) so that
      scenarios can observe state changes, initial state and dependency invocations.
  if_statement:
    rule: "Generated if statements have explicit else branches."

# ------------------------------------------------------------------------------
# 7. Scenario Rules
# ------------------------------------------------------------------------------

scenario:
  framework: "JUnit 5 Jupiter"
  one_case_rule: "One CaseNo equals one JUnit test case."
  title_rule: "Use CaseNo directly as the display name."
  case_preservation:
    - "Do not invent new CaseNo values."
    - "Do not merge multiple CaseNo values into one test."
    - "Do not split one CaseNo into multiple tests."
    - "Do not omit a CaseNo."
  form:
    rule: >
      The form is not fixed. @Test per CaseNo or @TestFactory with DynamicTest may be used.
      @ParameterizedTest may be used only when each case's judgment is passed as a parameter
      and changes the PASS/FAIL condition.
  oracle_preservation:
    rule: "Shared helpers must not erase the case-specific judgment."
  call_only:
    rule: >
      Test bodies express execution flow using Wrapper and test-side helpers. Raw SUT
      construction and ad-hoc test-data generation do not belong in the test body.
  loops:
    rule: "Do not place ad-hoc loops in test methods."

# ------------------------------------------------------------------------------
# 8. Data Retrieval and Object Assembly
# ------------------------------------------------------------------------------

test_data_flow:
  per_case:
    - "Collect every test-data-instruction row whose CaseNo matches the scenario CaseNo."
    - "Do not limit retrieval to TARGET rows; NORMAL rows are also required to execute the case."
    - "Obtain values from TestDataRuntime before the oracle and check isUsable()."
    - "Use referenceType and the Cleaner structure to select the Java receiving type."
    - "Map dataId to arguments by argument name, position and type, not by row order."
    - "Construct project DTO/Object graphs in generated test-side code."
    - "Pass the completed arguments to the Wrapper operation."

# ------------------------------------------------------------------------------
# 9. Oracle Rules
# ------------------------------------------------------------------------------

oracle:
  source:
    - "Observation / Expected / FailureDiscrimination of the test specification (master IDs, 'n. ID' per line)"
    - "verification content, expected result and decision criteria (natural language, same numbering n)"
  by_requirement:
    要: "Implement the judgments as written. Do not change them."
    不明: >
      Inspect whether Observation and Expected are correct for the case, using Javadoc,
      project information and the Cleaner structure. Correct them when they are wrong,
      implement the corrected judgments and record the inspection in the oracle inspection CSV.
    no_expectation_basis: >
      When a judgment needs a comparison partner (or a choice between occurs and not_occurs) that cannot be
      decided from the evidence, do not invent an expected value and do not weaken the judgment.
      Implement the other judgments, then call Assumptions.abort with the CaseNo and the judgment number
      at the end of the test. Record the case as "期待の根拠なし" in the oracle inspection CSV.
      Never stop the whole generation because of such cases.
  failure_discrimination:
    rule: "FailureDiscrimination is the opposite relation (opposite_id) of Expected."
  executable_mapping:
    rule: >
      Convert each judgment (observation target x relation) into JUnit assertions or Mockito
      verifications. The detailed mapping and inspection procedure are defined by the
      generation prompt.
  forbidden:
    - "Use the current SUT result as the expected value (self-reference)."
    - "Invent business requirements without evidence."

# ------------------------------------------------------------------------------
# 10. Build / Compilation Contract
# ------------------------------------------------------------------------------

build_contract:
  goal: "Generated Java sources must compile and execute in the actual target project."
  required_context:
    - "build files in environment/ (pom.xml, build.gradle and so on)"
    - "package structure from the Cleaner outputs"
  test_dependencies:
    rule: >
      JUnit 5 (junit-jupiter) and Mockito (mockito-core) are provided by the runtime dependency
      (com.ast_tool:junit-common-library). Do not add test dependencies. The target build files
      may not contain them.
  execution:
    rule: >
      Compilation and test execution are not performed during generation. The user adds the runtime
      dependency to the target test build and runs the tests. The absence of the runtime, its jar or the
      source code in the input is expected and is not a reason to stop; correctness is kept by matching the
      Cleaner outputs and the runtime design document.
  imports:
    rule: "Use only classes and packages present in the supplied project context, the runtime or the generated output."
  placeholders:
    rule: "Do not leave TODO, pseudocode, omitted methods, ellipses or unresolved imports."

# ------------------------------------------------------------------------------
# 11. Generation Procedure
# ------------------------------------------------------------------------------

generation_procedure:
  - step: 1
    action: "Read the complete prompt and all inputs before generating files."
  - step: 2
    action: "Build a complete map of CaseNo values, targets and 要不要."
  - step: 3
    action: "Join each CaseNo to all corresponding test-data-instruction rows."
  - step: 4
    action: "Read the Cleaner outputs, collaborators and build context and derive the test-side dependency graph."
  - step: 5
    action: "Inspect the oracle of the cases whose 要不要 is 不明."
  - step: 6
    action: "Determine the complete Wrapper operation set required by all scenarios."
  - step: 7
    action: "Generate Wrapper classes, the runtime fixture and shared test-side support code."
  - step: 8
    action: "Generate one executable JUnit test case per CaseNo with CaseNo as the display name."
  - step: 9
    action: "Connect TestDataRuntime values to DTO/Object construction and Wrapper invocation."
  - step: 10
    action: "Generate assertions and verifications from the judgments."
  - step: 11
    action: "Resolve packages, imports, mocks, fixtures, utilities and constants."
  - step: 12
    action: "Write the oracle inspection CSV."

# ------------------------------------------------------------------------------
# 12. Output Completeness
# ------------------------------------------------------------------------------

output_rules:
  complete_output:
    - "Return every generated Java source file and the oracle inspection CSV."
    - "Each file must include its relative output path."
    - "Each source file must be complete."
    - "Do not omit scenarios because they are numerous."
  validation_target:
    - "All CaseNo values are represented."
    - "All referenced Wrapper methods exist."
    - "All dataId references exist in the instruction data."
    - "All imports are resolvable."
    - "All DTO/Object construction paths are grounded in the Cleaner structure."

```
