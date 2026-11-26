package com.ast_tool.junit.common.container;

import com.ast_tool.junit.common.model.UnrepresentableReason;
import com.ast_tool.junit.common.model.UnrepresentableValueException;

import java.lang.reflect.Array;
import java.util.ArrayDeque;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.LinkedHashSet;
import java.util.LinkedList;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.Stack;
import java.util.TreeMap;
import java.util.TreeSet;
import java.util.Vector;
import java.util.concurrent.ConcurrentHashMap;

/**
 * Converts common convModel + Java referenceType into Java container implementations.
 * COLLECTION: Java arrays, List / Queue / Deque and their implementations.
 * SET: Set and its implementations. MAP: Map and its implementations.
 * A container type that does not allow null elements, keys or values reports NULL_IN_CONTAINER.
 */
public final class ContainerFactory {

    private final JavaReferenceTypeResolver types = new JavaReferenceTypeResolver();

    public Object createCollection(String convModel, String referenceType, List<Object> values) {
        String conv = convModel == null ? "" : convModel.trim().toUpperCase();
        String name = simpleName(types.rawType(referenceType));

        if ("SET".equals(conv)) {
            Set<Object> set = switch (name) {
                case "TreeSet", "SortedSet", "NavigableSet" -> {
                    requireNoNull(values, referenceType);
                    yield new TreeSet<>();
                }
                default -> new LinkedHashSet<>();
            };
            set.addAll(values);
            if (set.size() != values.size()) {
                throw new IllegalStateException(
                        "SET requires unique generated elements: referenceType=" + referenceType
                );
            }
            return set;
        }

        if (!"COLLECTION".equals(conv)) {
            throw new IllegalStateException("Not a COLLECTION/SET convModel: " + convModel);
        }

        if (types.isJavaArray(referenceType)) {
            Class<?> component = types.arrayComponentClass(referenceType);
            Object array = Array.newInstance(component, values.size());
            for (int i = 0; i < values.size(); i++) {
                Object value = values.get(i);
                if (value == null && component.isPrimitive()) {
                    throw new UnrepresentableValueException(
                            UnrepresentableReason.NULL_TO_PRIMITIVE,
                            "null element cannot be stored in " + referenceType
                    );
                }
                Array.set(array, i, value);
            }
            return array;
        }

        return switch (name) {
            case "LinkedList" -> new LinkedList<>(values);
            case "Vector" -> new Vector<>(values);
            case "Stack" -> {
                Stack<Object> stack = new Stack<>();
                stack.addAll(values);
                yield stack;
            }
            case "Queue", "Deque", "ArrayDeque" -> {
                requireNoNull(values, referenceType);
                yield new ArrayDeque<>(values);
            }
            default -> new ArrayList<>(values);
        };
    }

    public Map<Object, Object> createMap(String referenceType, List<Object> keys, List<Object> values) {
        if (keys.size() != values.size()) {
            throw new IllegalStateException("Map key/value counts differ");
        }
        String name = simpleName(types.rawType(referenceType));
        Map<Object, Object> result = switch (name) {
            case "TreeMap", "SortedMap", "NavigableMap" -> {
                requireNoNull(keys, referenceType);
                yield new TreeMap<>();
            }
            case "ConcurrentHashMap", "ConcurrentMap" -> {
                requireNoNull(keys, referenceType);
                requireNoNull(values, referenceType);
                yield new ConcurrentHashMap<>();
            }
            default -> new LinkedHashMap<>();
        };
        for (int i = 0; i < keys.size(); i++) {
            result.put(keys.get(i), values.get(i));
            if (result.size() != i + 1) {
                throw new IllegalStateException("Map key collision at elementIndex=" + i);
            }
        }
        return result;
    }

    @SuppressWarnings("unchecked")
    public <T> T cast(Object value, Class<T> requestedType) {
        if (value == null) {
            return null;
        }
        if (requestedType.isPrimitive()) {
            return (T) value;
        }
        if (!requestedType.isInstance(value)) {
            throw new IllegalStateException(
                    "Generated container type " + value.getClass().getName()
                            + " is not assignable to requested type " + requestedType.getName()
            );
        }
        return requestedType.cast(value);
    }

    private static void requireNoNull(List<Object> values, String referenceType) {
        if (values.contains(null)) {
            throw new UnrepresentableValueException(
                    UnrepresentableReason.NULL_IN_CONTAINER,
                    "null cannot be stored in " + referenceType
            );
        }
    }

    private static String simpleName(String raw) {
        int dot = raw.lastIndexOf('.');
        return dot >= 0 ? raw.substring(dot + 1) : raw;
    }
}
