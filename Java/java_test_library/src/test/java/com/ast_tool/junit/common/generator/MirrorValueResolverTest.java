package com.ast_tool.junit.common.generator;

import com.ast_tool.junit.common.model.UnrepresentableReason;
import com.ast_tool.junit.common.model.UnrepresentableValueException;
import com.ast_tool.junit.common.model.ValueState;
import org.junit.jupiter.api.Test;

import static com.ast_tool.junit.common.generator.MirrorCatalogCoverageTest.instruction;
import static org.junit.jupiter.api.Assertions.*;

class MirrorValueResolverTest {

    private final MirrorValueResolver resolver = new MirrorValueResolver();

    @Test
    void xOnlyIsFittedIntoTheStringBounds() {
        assertEquals("AbC", value("STRING", "hw_alpha", "-", "-", "-", "-", "-"));
        assertEquals("Ab", value("STRING", "hw_alpha", "-", "-", "-", "2", "-"));
        assertEquals("AbCAb", value("STRING", "hw_alpha", "-", "-", "5", "-", "-"));
        assertEquals("AbC", value("NUMBER", "hw_alpha", "-", "-", "5", "-", "-"));
    }

    @Test
    void hwHiraganaUsesTheHalfWidthKatakanaSeed() {
        assertEquals(value("STRING", "hw_katakana", "-", "-", "-", "-", "-"),
                value("STRING", "hw_hiragana", "-", "-", "-", "-", "-"));
    }

    @Test
    void xAndYForStringRepeatTheSeed() {
        assertEquals("AbCAb", value("STRING", "hw_alpha", "length_max", "-", "1", "5", "-"));
        assertEquals("", value("STRING", "hw_alpha", "length_empty", "-", "1", "5", "-"));
        assertEquals(ValueState.NULL, resolver.resolve(
                instruction("STRING", "hw_alpha", "length_null", "-", "1", "5", "-")).state());
    }

    @Test
    void xAndYForNumbersUseTheNotationOfX() {
        assertEquals("１００", value("NUMBER", "fw_integer", "length_max", "-", "1", "100", "-"));
        assertEquals("FF", value("NUMBER", "hw_hex", "length_max", "-", "1", "255", "-"));
        assertEquals("１１１", value("NUMBER", "fw_integer", "digit_max", "-", "1", "3", "-"));

        UnrepresentableValueException ex = assertThrows(UnrepresentableValueException.class,
                () -> resolver.resolve(instruction("DECIMAL", "hw_binary", "length_min", "-", "0.5", "1", "-")));
        assertEquals(UnrepresentableReason.NOT_CONVERTIBLE, ex.reason());
    }

    @Test
    void digitsOfIntegerAndDecimal() {
        assertEquals("111", value("NUMBER", "-", "digit_max", "-", "1", "3", "-"));
        assertEquals("1.11", value("DECIMAL", "-", "digit_min", "-", "1", "3", "2"));

        UnrepresentableValueException ex = assertThrows(UnrepresentableValueException.class,
                () -> resolver.resolve(instruction("NUMBER", "-", "digit_min", "-", "-", "3", "-")));
        assertEquals(UnrepresentableReason.BOUNDARY_UNDEFINED, ex.reason());
    }

    @Test
    void xAndZUseTheXSeedInTheVariablePart() {
        assertEquals("　", value("STRING", "fw_space", "-", "space", "-", "-", "-"));
        assertEquals("03-1234-5678", value("STRING", "hw_hyphen", "-", "phone_with_hyphen", "-", "-", "-"));
        assertEquals("user＠example.com", value("STRING", "fw_at_sign", "-", "full-width@", "-", "-", "-"));
        assertEquals("' OR '1'='1", value("STRING", "-", "-", "sql", "-", "-", "-"));
    }

    @Test
    void yAndZFitThePatternToTheLength() {
        assertEquals("00003-1234-5678", value("STRING", "-", "length_max", "phone_with_hyphen", "1", "15", "-"));
        assertEquals("-5678", value("STRING", "-", "length_min", "phone_with_hyphen", "5", "15", "-"));
        assertEquals("aaaauser@example.com",
                value("STRING", "hw_at_sign", "length_max", "half-width@", "1", "20", "-"));
    }

    @Test
    void undefinedCombinationsAreDefects() {
        assertThrows(IllegalStateException.class,
                () -> resolver.resolve(instruction("STRING", "hw_alpha", "-", "sql", "-", "-", "-")));
        assertThrows(IllegalStateException.class,
                () -> resolver.resolve(instruction("STRING", "-", "length_max", "sql", "1", "5", "-")));
        assertThrows(IllegalStateException.class,
                () -> resolver.resolve(instruction("NUMBER", "hw_alpha", "length_max", "-", "1", "5", "-")));
    }

    private String value(String conv, String x, String y, String z, String min, String max, String fraction) {
        return resolver.resolve(instruction(conv, x, y, z, min, max, fraction)).serializedValue();
    }
}
