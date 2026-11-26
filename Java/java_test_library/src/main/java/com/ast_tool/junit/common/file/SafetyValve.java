package com.ast_tool.junit.common.file;

import java.nio.file.Files;
import java.nio.file.Path;

/**
 * Decides whether a security-sensitive file (Zip bomb, pixel bomb, EICAR test string, macro file,
 * and their mix) may be created.
 *
 * <p>Flow (progress file P-15 B, #56/#57):
 * <ol>
 *   <li>If the lock file exists, do not create the file (BLOCKED).</li>
 *   <li>Else if the allow file exists, create it.</li>
 *   <li>Else (neither exists), it is not permitted, so do not create it (BLOCKED).</li>
 * </ol>
 * Only the allow file opens creation; by default nothing is created.
 * The runtime does not skip the test; it returns BLOCKED and the generated test code skips.
 *
 * <p>Paths come from system properties {@code testDataFileLock} and {@code testDataFileAllow}.
 */
public final class SafetyValve {

    /** The security-sensitive Z IDs. */
    public static final java.util.Set<String> DANGEROUS_Z = java.util.Set.of(
            "file_security_zip_bomb",
            "file_security_pixel_bomb",
            "file_security_embedded_eicar_test_string",
            "file_security_file_with_macros",
            "file_security_multiple_chaotic_mix"
    );

    private final Path lockFile;
    private final Path allowFile;

    public SafetyValve(Path lockFile, Path allowFile) {
        this.lockFile = lockFile;
        this.allowFile = allowFile;
    }

    public static SafetyValve fromSystemProperties() {
        return new SafetyValve(
                path(System.getProperty("testDataFileLock")),
                path(System.getProperty("testDataFileAllow"))
        );
    }

    public static boolean isDangerous(String zId) {
        return DANGEROUS_Z.contains(zId);
    }

    /** True when a dangerous file may be created (lock absent and allow present). */
    public boolean isAllowed() {
        if (lockFile != null && Files.exists(lockFile)) {
            return false;
        }
        return allowFile != null && Files.exists(allowFile);
    }

    public String blockedDetail(String zId) {
        if (lockFile != null && Files.exists(lockFile)) {
            return "locked: " + zId + " (lock file present: " + lockFile + ")";
        }
        return "not permitted: " + zId + " (set an allow file via -DtestDataFileAllow to enable)";
    }

    private static Path path(String value) {
        return value == null || value.isBlank() ? null : Path.of(value);
    }
}
