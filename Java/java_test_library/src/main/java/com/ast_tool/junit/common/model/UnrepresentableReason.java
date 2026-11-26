package com.ast_tool.junit.common.model;

/**
 * Why a value cannot be created or passed as the requested Java type.
 * These are properties of the type or the language, not runtime defects.
 * Unknown Mirror IDs and broken instructions are defects and are thrown as exceptions instead.
 */
public enum UnrepresentableReason {
    /** A boundary Mirror ID was requested, but the boundary (validationMin / validationMax) is not defined. */
    BOUNDARY_UNDEFINED,
    /** The length or element count would be negative. */
    NEGATIVE_SIZE,
    /** null cannot be passed as a primitive type. */
    NULL_TO_PRIMITIVE,
    /** The generated value cannot be converted to the requested type. */
    NOT_CONVERTIBLE,
    /** A char can hold exactly one UTF-16 code unit. */
    CHAR_LENGTH,
    /** The requested container type does not allow null elements, keys or values. */
    NULL_IN_CONTAINER
}
