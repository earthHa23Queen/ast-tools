package com.ast_tool.junit.common;

import com.ast_tool.junit.common.model.UnrepresentableReason;

/**
 * Result of {@link TestDataRuntime#getValue(String, String, Class)}.
 *
 * <ul>
 *   <li>VALUE / NULL / EMPTY: usable. NULL means "intentionally pass null".</li>
 *   <li>UNREPRESENTABLE: the value cannot be created or passed as the requested Java type
 *       (a property of the type or the language).</li>
 *   <li>BLOCKED: a security-sensitive file was not created because it was not permitted.</li>
 * </ul>
 *
 * <p>The runtime does not decide what the test does with UNREPRESENTABLE or BLOCKED; the test code decides
 * (for example, skip the test with the reason). The two are kept distinct so that a type-unreachable skip
 * and a safety-valve skip can be told apart.
 */
public final class TestValue<T> {

    public enum State {
        VALUE,
        NULL,
        EMPTY,
        UNREPRESENTABLE,
        BLOCKED
    }

    private final State state;
    private final T value;
    private final UnrepresentableReason reason;
    private final String detail;

    private TestValue(State state, T value, UnrepresentableReason reason, String detail) {
        this.state = state;
        this.value = value;
        this.reason = reason;
        this.detail = detail == null ? "" : detail;
    }

    static <T> TestValue<T> usable(State state, T value) {
        if (state == State.UNREPRESENTABLE || state == State.BLOCKED) {
            throw new IllegalArgumentException("Use unrepresentable() / blocked()");
        }
        return new TestValue<>(state, value, null, "");
    }

    static <T> TestValue<T> unrepresentable(UnrepresentableReason reason, String detail) {
        return new TestValue<>(State.UNREPRESENTABLE, null, reason, detail);
    }

    static <T> TestValue<T> blocked(String detail) {
        return new TestValue<>(State.BLOCKED, null, null, detail);
    }

    public State state() {
        return state;
    }

    public boolean isUsable() {
        return state != State.UNREPRESENTABLE && state != State.BLOCKED;
    }

    /**
     * Returns the value. Throws when the state is UNREPRESENTABLE or BLOCKED,
     * so that an unhandled state is not silently passed on as null.
     */
    public T value() {
        if (!isUsable()) {
            throw new IllegalStateException("Value is not usable: " + state + ": " + detail);
        }
        return value;
    }

    /** The reason when UNREPRESENTABLE, otherwise null. */
    public UnrepresentableReason reason() {
        return reason;
    }

    /** Details when UNREPRESENTABLE or BLOCKED, otherwise empty. */
    public String detail() {
        return detail;
    }

    @Override
    public String toString() {
        return isUsable()
                ? "TestValue[" + state + ", " + value + "]"
                : "TestValue[" + state + ", " + (reason == null ? "" : reason + ": ") + detail + "]";
    }
}
