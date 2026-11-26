package com.ast_tool.junit.common.model;

/**
 * Signals that a security-sensitive file was not created because it was not permitted
 * (the safety valve). Used inside the runtime only. TestDataRuntime converts it into a
 * TestValue with state BLOCKED, so it never reaches the generated test code as an exception.
 */
public final class FileBlockedException extends RuntimeException {

    public FileBlockedException(String detail) {
        super(detail);
    }
}
