package com.ast_tool.junit.common.file;

import com.ast_tool.junit.common.model.UnrepresentableReason;
import com.ast_tool.junit.common.model.UnrepresentableValueException;

import java.lang.reflect.Constructor;
import java.nio.file.Path;

/**
 * Converts a generated file into the requested Java type.
 *
 * <ul>
 *   <li>java.io.File / java.nio.file.Path: the file on disk.</li>
 *   <li>org.springframework.web.multipart.MultipartFile: a Spring MockMultipartFile built by reflection
 *       (spring-test must be on the classpath). The logical file name becomes the original file name.</li>
 * </ul>
 * Any other type is reported as UNREPRESENTABLE (a project-specific file wrapper is not built here).
 */
public final class FileConverter {

    public Object convert(Class<?> type, Path path, String logicalName, String contentType, byte[] content) {
        if (type == java.io.File.class) {
            return path.toFile();
        }
        if (type == Path.class || type.isAssignableFrom(Path.class)) {
            return path;
        }
        String typeName = type.getName();
        if ("org.springframework.web.multipart.MultipartFile".equals(typeName)
                || type.isInterface() && implementsMultipartFile(type)) {
            return mockMultipartFile(logicalName, contentType, content, type);
        }
        if (type == Object.class) {
            return path.toFile();
        }
        throw new UnrepresentableValueException(
                UnrepresentableReason.NOT_CONVERTIBLE,
                "File cannot be converted to " + type.getName()
        );
    }

    private static boolean implementsMultipartFile(Class<?> type) {
        for (Class<?> i : type.getInterfaces()) {
            if ("org.springframework.web.multipart.MultipartFile".equals(i.getName())) {
                return true;
            }
        }
        return false;
    }

    private static Object mockMultipartFile(String logicalName, String contentType, byte[] content, Class<?> type) {
        try {
            Class<?> mock = Class.forName("org.springframework.mock.web.MockMultipartFile");
            Constructor<?> ctor = mock.getConstructor(String.class, String.class, String.class, byte[].class);
            Object instance = ctor.newInstance("file", logicalName, contentType, content);
            if (!type.isInstance(instance)) {
                throw new UnrepresentableValueException(
                        UnrepresentableReason.NOT_CONVERTIBLE,
                        "MockMultipartFile is not a " + type.getName()
                );
            }
            return instance;
        } catch (ClassNotFoundException | NoSuchMethodException e) {
            throw new UnrepresentableValueException(
                    UnrepresentableReason.NOT_CONVERTIBLE,
                    "MockMultipartFile (spring-test) is not on the classpath"
            );
        } catch (ReflectiveOperationException e) {
            throw new IllegalStateException("Failed to build MockMultipartFile", e);
        }
    }
}
