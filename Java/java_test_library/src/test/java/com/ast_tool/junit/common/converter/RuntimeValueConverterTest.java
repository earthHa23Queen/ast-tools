package com.ast_tool.junit.common.converter;

import com.ast_tool.junit.common.model.UnrepresentableReason;
import com.ast_tool.junit.common.model.UnrepresentableValueException;
import com.ast_tool.junit.common.model.ValueState;
import org.junit.jupiter.api.Test;

import java.time.Instant;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.LocalTime;
import java.time.OffsetDateTime;
import java.time.OffsetTime;
import java.time.ZoneOffset;
import java.time.ZonedDateTime;

import static org.junit.jupiter.api.Assertions.*;

class RuntimeValueConverterTest {

    private static final String DATETIME = "2000-01-01T00:00:00";
    private static final Instant UTC_INSTANT = Instant.parse("2000-01-01T00:00:00Z");

    private final RuntimeValueConverter converter = new RuntimeValueConverter();

    @Test
    void dateTimeTypesWithoutOffsetAreUtc() {
        assertEquals(LocalDateTime.of(2000, 1, 1, 0, 0), convert(DATETIME, LocalDateTime.class));
        assertEquals(UTC_INSTANT, convert(DATETIME, Instant.class));
        assertEquals(OffsetDateTime.of(2000, 1, 1, 0, 0, 0, 0, ZoneOffset.UTC), convert(DATETIME, OffsetDateTime.class));
        assertEquals(UTC_INSTANT, convert(DATETIME, ZonedDateTime.class).toInstant());
        assertEquals(UTC_INSTANT, convert(DATETIME, java.util.Date.class).toInstant());
        assertEquals(UTC_INSTANT, convert(DATETIME, java.sql.Timestamp.class).toInstant());
    }

    @Test
    void timeTypesUseTheTimePart() {
        assertEquals(LocalTime.MIDNIGHT, convert(DATETIME, LocalTime.class));
        assertEquals(OffsetTime.of(LocalTime.MIDNIGHT, ZoneOffset.UTC), convert(DATETIME, OffsetTime.class));
        assertEquals(java.sql.Time.valueOf(LocalTime.MIDNIGHT), convert(DATETIME, java.sql.Time.class));
    }

    @Test
    void dateTypes() {
        assertEquals(LocalDate.of(2000, 1, 1), convert("2000-01-01", LocalDate.class));
        assertEquals(java.sql.Date.valueOf(LocalDate.of(2000, 1, 1)), convert("2000-01-01", java.sql.Date.class));
    }

    @Test
    void offsetIsKeptForInstantButNotAcceptedByLocalDateTime() {
        assertEquals(Instant.parse("1999-12-31T15:00:00Z"), convert("2000-01-01T00:00:00+09:00", Instant.class));
        assertReason(UnrepresentableReason.NOT_CONVERTIBLE, "2000-01-01T00:00:00+09:00", LocalDateTime.class);
    }

    @Test
    void booleanIsStrict() {
        assertEquals(Boolean.TRUE, convert("TRUE", Boolean.class));
        assertReason(UnrepresentableReason.NOT_CONVERTIBLE, "yes", Boolean.class);
    }

    @Test
    void charHoldsExactlyOneUnit() {
        assertEquals('A', convert("A", char.class));
        assertReason(UnrepresentableReason.CHAR_LENGTH, "😀", char.class);
    }

    @Test
    void emptyIsNotANumber() {
        UnrepresentableValueException ex = assertThrows(
                UnrepresentableValueException.class,
                () -> converter.convert(ValueState.EMPTY, "", Integer.class)
        );
        assertEquals(UnrepresentableReason.NOT_CONVERTIBLE, ex.reason());
    }

    @Test
    void nullToPrimitive() {
        UnrepresentableValueException ex = assertThrows(
                UnrepresentableValueException.class,
                () -> converter.convert(ValueState.NULL, "", int.class)
        );
        assertEquals(UnrepresentableReason.NULL_TO_PRIMITIVE, ex.reason());
        assertNull(converter.convert(ValueState.NULL, "", Integer.class));
    }

    @Test
    void projectClassIsADefect() {
        assertThrows(IllegalStateException.class, () -> converter.convert(ValueState.VALUE, "x", ProjectDto.class));
    }

    private <T> T convert(String value, Class<T> type) {
        return converter.convert(ValueState.VALUE, value, type);
    }

    private void assertReason(UnrepresentableReason expected, String value, Class<?> type) {
        UnrepresentableValueException ex = assertThrows(
                UnrepresentableValueException.class,
                () -> converter.convert(ValueState.VALUE, value, type)
        );
        assertEquals(expected, ex.reason());
    }

    private static final class ProjectDto {
    }
}
