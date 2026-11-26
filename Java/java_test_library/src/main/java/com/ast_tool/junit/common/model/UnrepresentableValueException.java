package com.ast_tool.junit.common.model;

/**
 * Signals that a value cannot be created or passed as the requested Java type.
 * Used inside the runtime only. TestDataRuntime converts it into a TestValue with state UNREPRESENTABLE,
 * so it never reaches the generated test code.
 */
public final class UnrepresentableValueException extends RuntimeException {

    private final UnrepresentableReason reason;
    private final String detail;

    /** true after the node that caused it has been marked, so that parent containers do not mark themselves. */
    private boolean attached;

    public UnrepresentableValueException(UnrepresentableReason reason, String detail) {
        super(reason.name() + ": " + detail);
        this.reason = reason;
        this.detail = detail == null ? "" : detail;
    }

    public UnrepresentableValueException(UnrepresentableReason reason, String detail, Throwable cause) {
        super(reason.name() + ": " + detail, cause);
        this.reason = reason;
        this.detail = detail == null ? "" : detail;
    }

    public UnrepresentableReason reason() {
        return reason;
    }

    public String detail() {
        return detail;
    }

    public boolean isAttached() {
        return attached;
    }

    public void markAttached() {
        this.attached = true;
    }
}
