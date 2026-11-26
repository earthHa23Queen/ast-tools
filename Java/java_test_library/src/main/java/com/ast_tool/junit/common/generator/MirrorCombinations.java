package com.ast_tool.junit.common.generator;

import java.util.Map;
import java.util.Set;

/**
 * Combinations of Mirror axes that have a defined value.
 * Y decides the length / count / digits, X decides the characters, Z decides the pattern.
 *
 * <ul>
 *   <li>X + Z: only the pairs of z_x_element.csv. The variable part of the Z pattern uses the X seed.</li>
 *   <li>Y + Z: only the Z marked "Yあり" in z_x_element.csv. The Z pattern is kept and fitted to the Y length.</li>
 * </ul>
 * Pairs that belong to files (csv_*, filename_*, file_security_*) are applied when a FILE value is generated.
 * Any other combination is not defined and is thrown as a defect.
 */
final class MirrorCombinations {

    private MirrorCombinations() {
    }

    static final Map<String, Set<String>> X_FOR_Z = Map.of(
            "sql", Set.of("hw_escape"),
            "os_command", Set.of("hw_escape"),
            "html/script", Set.of("hw_escape"),
            "half-width@", Set.of("hw_at_sign"),
            "full-width@", Set.of("fw_at_sign"),
            "phone_with_hyphen", Set.of("hw_hyphen"),
            "postal_with_hyphen", Set.of("hw_hyphen"),
            "space", Set.of("hw_space", "fw_space"),
            "surrogate_pair", Set.of("fw_surrogate"),
            "environment-dependent_character", Set.of("fw_env_dependent")
    );

    /** Z that can be combined with Y, and the character used to fill up to the Y length. */
    static final Map<String, String> FILLER_FOR_Z_WITH_Y = Map.of(
            "half-width@", "a",
            "full-width@", "a",
            "phone_with_hyphen", "0",
            "postal_with_hyphen", "0"
    );

    static boolean isXzPair(String zId, String xId) {
        Set<String> xs = X_FOR_Z.get(zId);
        return xs != null && xs.contains(xId);
    }
}
