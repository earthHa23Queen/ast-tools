package com.ast_tool.junit.common.converter;

import com.ast_tool.junit.common.model.UnrepresentableReason;
import com.ast_tool.junit.common.model.UnrepresentableValueException;
import com.ast_tool.junit.common.model.ValueState;

import java.math.BigDecimal;
import java.math.BigInteger;
import java.time.DateTimeException;
import java.time.Instant;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.LocalTime;
import java.time.OffsetDateTime;
import java.time.OffsetTime;
import java.time.ZoneOffset;
import java.time.ZonedDateTime;
import java.time.format.DateTimeParseException;
import java.util.UUID;

/**
 * Converts a generated (serialized) value into the requested Java type.
 *
 * <p>When the requested type cannot hold the value, {@link UnrepresentableValueException} is thrown
 * (null to a primitive, a value that cannot be parsed, a char that is not exactly one UTF-16 unit).
 * A project-specific class is not converted; that is a defect of the caller and throws IllegalStateException.
 *
 * <p>Date and time values are ISO-8601 strings. A value without an offset is interpreted as UTC,
 * so the result never depends on the default time zone. Time types use the time part of a date-time value.
 */
public final class RuntimeValueConverter {

    @SuppressWarnings("unchecked")
    public <T> T convert(ValueState state, String serialized, Class<T> type) {
        if (state == ValueState.NULL || state == ValueState.NO_VALUE) {
            if (type.isPrimitive()) {
                throw new UnrepresentableValueException(
                        UnrepresentableReason.NULL_TO_PRIMITIVE,
                        "null cannot be passed as " + type.getName()
                );
            }
            return null;
        }

        String value = serialized == null ? "" : serialized;
        try {
            return (T) convertValue(value, type);
        } catch (DateTimeException | IllegalArgumentException e) {
            throw new UnrepresentableValueException(
                    UnrepresentableReason.NOT_CONVERTIBLE,
                    "'" + value + "' cannot be converted to " + type.getName(),
                    e
            );
        }
    }

    @SuppressWarnings({"unchecked", "rawtypes"})
    private Object convertValue(String value, Class<?> type) {
        if (type == String.class || type == Object.class || type == CharSequence.class) {
            return value;
        }
        if (type == Character.class || type == char.class) {
            if (value.length() != 1) {
                throw new UnrepresentableValueException(
                        UnrepresentableReason.CHAR_LENGTH,
                        "'" + value + "' is not a single char"
                );
            }
            return value.charAt(0);
        }
        if (type == Integer.class || type == int.class) {
            return Integer.valueOf(value);
        }
        if (type == Long.class || type == long.class) {
            return Long.valueOf(value);
        }
        if (type == Short.class || type == short.class) {
            return Short.valueOf(value);
        }
        if (type == Byte.class || type == byte.class) {
            return Byte.valueOf(value);
        }
        if (type == Double.class || type == double.class) {
            return Double.valueOf(value);
        }
        if (type == Float.class || type == float.class) {
            return Float.valueOf(value);
        }
        if (type == BigDecimal.class) {
            return new BigDecimal(value);
        }
        if (type == BigInteger.class) {
            return new BigInteger(value);
        }
        if (type == Boolean.class || type == boolean.class) {
            if ("true".equalsIgnoreCase(value)) {
                return Boolean.TRUE;
            }
            if ("false".equalsIgnoreCase(value)) {
                return Boolean.FALSE;
            }
            throw new IllegalArgumentException("Not a boolean: " + value);
        }
        if (type == LocalDate.class) {
            return LocalDate.parse(value);
        }
        if (type == java.sql.Date.class) {
            return java.sql.Date.valueOf(LocalDate.parse(value));
        }
        if (type == LocalDateTime.class) {
            return LocalDateTime.parse(value);
        }
        if (type == OffsetDateTime.class) {
            return offsetDateTime(value);
        }
        if (type == ZonedDateTime.class) {
            try {
                return ZonedDateTime.parse(value);
            } catch (DateTimeParseException e) {
                return offsetDateTime(value).toZonedDateTime();
            }
        }
        if (type == Instant.class) {
            return offsetDateTime(value).toInstant();
        }
        if (type == java.sql.Timestamp.class) {
            return java.sql.Timestamp.from(offsetDateTime(value).toInstant());
        }
        if (type == java.util.Date.class) {
            return java.util.Date.from(offsetDateTime(value).toInstant());
        }
        if (type == LocalTime.class) {
            return localTime(value);
        }
        if (type == OffsetTime.class) {
            return offsetTime(value);
        }
        if (type == java.sql.Time.class) {
            return java.sql.Time.valueOf(localTime(value));
        }
        if (type == UUID.class) {
            return UUID.fromString(value);
        }
        if (type.isEnum()) {
            return Enum.valueOf((Class<? extends Enum>) type.asSubclass(Enum.class), value);
        }
        throw new IllegalStateException(
                "Project-specific Object conversion is not supported: " + type.getName()
        );
    }

    private static OffsetDateTime offsetDateTime(String value) {
        try {
            return OffsetDateTime.parse(value);
        } catch (DateTimeParseException e) {
            return LocalDateTime.parse(value).atOffset(ZoneOffset.UTC);
        }
    }

    private static LocalTime localTime(String value) {
        try {
            return LocalTime.parse(value);
        } catch (DateTimeParseException first) {
            try {
                return OffsetTime.parse(value).toLocalTime();
            } catch (DateTimeParseException second) {
                return offsetDateTime(value).toLocalTime();
            }
        }
    }

    private static OffsetTime offsetTime(String value) {
        try {
            return OffsetTime.parse(value);
        } catch (DateTimeParseException first) {
            try {
                return LocalTime.parse(value).atOffset(ZoneOffset.UTC);
            } catch (DateTimeParseException second) {
                return offsetDateTime(value).toOffsetTime();
            }
        }
    }
}
