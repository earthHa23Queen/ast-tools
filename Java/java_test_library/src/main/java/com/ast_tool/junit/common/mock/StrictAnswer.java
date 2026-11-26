package com.ast_tool.junit.common.mock;

import org.mockito.Mockito;
import org.mockito.invocation.InvocationOnMock;
import org.mockito.stubbing.Answer;

import java.io.Serializable;
import java.lang.reflect.Method;

/**
 * Default answer of a strict mock: any call without a specified response throws {@link UnstubbedCallError}.
 * toString / equals / hashCode are excluded and keep Mockito's default behavior.
 */
final class StrictAnswer implements Answer<Object>, Serializable {

    private static final long serialVersionUID = 1L;

    @Override
    public Object answer(InvocationOnMock invocation) throws Throwable {
        if (isExcluded(invocation.getMethod())) {
            return Mockito.RETURNS_DEFAULTS.answer(invocation);
        }
        throw new UnstubbedCallError(invocation.toString());
    }

    private static boolean isExcluded(Method method) {
        Class<?>[] params = method.getParameterTypes();
        switch (method.getName()) {
            case "toString":
            case "hashCode":
                return params.length == 0;
            case "equals":
                return params.length == 1 && params[0] == Object.class;
            default:
                return false;
        }
    }
}
