package com.ast_tool.junit.common.model;

public enum ValueState {
    NULL,
    EMPTY,
    VALUE,
    NO_VALUE,
    /** The value cannot be created or passed as the requested Java type (see UnrepresentableReason). */
    UNREPRESENTABLE,
    /** A file was not created because it was not permitted (the security safety valve). */
    BLOCKED
}
