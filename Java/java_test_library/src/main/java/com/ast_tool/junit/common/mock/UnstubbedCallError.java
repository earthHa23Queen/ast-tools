package com.ast_tool.junit.common.mock;

/**
 * Thrown by a mock from {@link StrictMocks} when the code under test calls a method whose response
 * was not specified. It extends {@link Error} (not Exception) so that {@code catch (Exception e)} in the
 * code under test cannot swallow it, and not {@link AssertionError} so that JUnit reports it as an error
 * of the test setup, separated from a failed assertion.
 */
public final class UnstubbedCallError extends Error {

    public UnstubbedCallError(String invocation) {
        super("Unstubbed call: " + invocation
                + ". Specify the response with doReturn / doThrow / doAnswer / doNothing before the call.");
    }
}
