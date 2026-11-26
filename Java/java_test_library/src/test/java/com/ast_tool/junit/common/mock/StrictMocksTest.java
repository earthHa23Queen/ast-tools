package com.ast_tool.junit.common.mock;

import org.junit.jupiter.api.Test;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.Mockito.*;

class StrictMocksTest {

    interface Repository {
        String find(int id);

        void save(String value);
    }

    static final class FinalService {
        String name() {
            return "real";
        }
    }

    /** Stands for code under test that swallows every Exception. */
    private static String findSwallowingExceptions(Repository repository) {
        try {
            return repository.find(1);
        } catch (Exception e) {
            return "swallowed";
        }
    }

    @Test
    void unstubbedCallThrows() {
        Repository repository = StrictMocks.mock(Repository.class);
        UnstubbedCallError error = assertThrows(UnstubbedCallError.class, () -> repository.find(1));
        assertTrue(error.getMessage().contains("find"));
    }

    @Test
    void catchExceptionDoesNotSwallowIt() {
        Repository repository = StrictMocks.mock(Repository.class);
        assertThrows(UnstubbedCallError.class, () -> findSwallowingExceptions(repository));
    }

    @Test
    void doFamilySpecifiesTheResponse() {
        Repository repository = StrictMocks.mock(Repository.class, "repository");
        doReturn("value").when(repository).find(1);
        doThrow(new IllegalStateException("boom")).when(repository).find(2);
        doNothing().when(repository).save("x");

        assertEquals("value", repository.find(1));
        assertThrows(IllegalStateException.class, () -> repository.find(2));
        assertDoesNotThrow(() -> repository.save("x"));
        assertEquals("swallowed", findSwallowingExceptions(stubbedToThrow()));
    }

    @Test
    void differentArgumentsAreUnstubbed() {
        Repository repository = StrictMocks.mock(Repository.class);
        doReturn("value").when(repository).find(1);
        assertThrows(UnstubbedCallError.class, () -> repository.find(3));
    }

    @Test
    void voidMethodWithoutDoNothingThrows() {
        Repository repository = StrictMocks.mock(Repository.class);
        assertThrows(UnstubbedCallError.class, () -> repository.save("x"));
    }

    @Test
    void objectMethodsAreExcluded() {
        Repository repository = StrictMocks.mock(Repository.class, "repository");
        assertDoesNotThrow(repository::toString);
        assertDoesNotThrow(repository::hashCode);
        assertTrue(repository.equals(repository));
        assertFalse(repository.equals(StrictMocks.mock(Repository.class)));
    }

    @Test
    void verifyCanBeUsed() {
        Repository repository = StrictMocks.mock(Repository.class);
        doNothing().when(repository).save("x");
        repository.save("x");
        verify(repository).save("x");
        verify(repository, never()).find(anyInt());
    }

    @Test
    void whenFormCannotBeUsed() {
        Repository repository = StrictMocks.mock(Repository.class);
        assertThrows(UnstubbedCallError.class, () -> when(repository.find(1)).thenReturn("value"));
    }

    @Test
    void finalClassCanBeMocked() {
        FinalService service = StrictMocks.mock(FinalService.class);
        assertThrows(UnstubbedCallError.class, service::name);
        doReturn("stub").when(service).name();
        assertEquals("stub", service.name());
    }

    private static Repository stubbedToThrow() {
        Repository repository = StrictMocks.mock(Repository.class);
        doThrow(new IllegalStateException("boom")).when(repository).find(1);
        return repository;
    }
}
