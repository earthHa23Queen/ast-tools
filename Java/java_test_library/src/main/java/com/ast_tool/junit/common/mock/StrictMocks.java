package com.ast_tool.junit.common.mock;

import org.mockito.Mockito;

/**
 * Creates mocks whose unstubbed calls throw {@link UnstubbedCallError}.
 *
 * <p>Specify responses with {@code doReturn(x).when(mock).method(args)}, {@code doThrow},
 * {@code doAnswer} or {@code doNothing}. The form {@code when(mock.method(args)).thenReturn(x)} cannot be
 * used, because the call inside {@code when(...)} reaches the default answer and throws. Methods without
 * a return value also need {@code doNothing()}. A call with arguments different from the stubbed ones
 * is an unstubbed call. {@code verify(mock).method(args)} can be used as usual.
 */
public final class StrictMocks {

    private StrictMocks() {
    }

    public static <T> T mock(Class<T> type) {
        return Mockito.mock(type, Mockito.withSettings().defaultAnswer(new StrictAnswer()));
    }

    public static <T> T mock(Class<T> type, String name) {
        return Mockito.mock(type, Mockito.withSettings().name(name).defaultAnswer(new StrictAnswer()));
    }
}
