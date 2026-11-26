package com.ast_tool.junit.common.file;

/**
 * The deterministic plan for a generated file: its name and its bytes.
 * The runtime writes the bytes to the file directory and wraps the result in File / Path / MultipartFile.
 */
public record FilePlan(String fileName, byte[] content, String contentType) {
}
