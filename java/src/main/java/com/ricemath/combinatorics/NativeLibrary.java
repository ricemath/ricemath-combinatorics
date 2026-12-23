package com.ricemath.combinatorics;

import java.io.IOException;
import java.io.InputStream;
import java.lang.foreign.Arena;
import java.lang.foreign.SymbolLookup;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.StandardCopyOption;

final class NativeLibrary {
    private NativeLibrary() { }
    // FFM needs native access; descriptors and confined buffers enforce the C contract.
    @SuppressWarnings("restricted")
    static SymbolLookup load() {
        String file = System.mapLibraryName("ricemath_combinatorics_capi");
        String property = System.getProperty("ricemath.combinatorics.lib");
        String environment = System.getenv("RICEMATH_COMBINATORICS_LIB");
        String chosen = property != null && !property.isBlank() ? property : environment;
        try {
            if (chosen != null && !chosen.isBlank()) {
                return SymbolLookup.libraryLookup(Path.of(chosen).toAbsolutePath(), Arena.global());
            }
            try (InputStream stream = NativeLibrary.class.getResourceAsStream("/native/" + file)) {
                if (stream != null) {
                    Path extracted = Files.createTempFile("ricemath-combinatorics-", "-" + file);
                    extracted.toFile().deleteOnExit();
                    Files.copy(stream, extracted, StandardCopyOption.REPLACE_EXISTING);
                    return SymbolLookup.libraryLookup(extracted, Arena.global());
                }
            }
            System.loadLibrary("ricemath_combinatorics_capi");
            return SymbolLookup.loaderLookup();
        } catch (IOException | IllegalArgumentException | UnsatisfiedLinkError error) {
            var failure = new UnsatisfiedLinkError("Cannot load " + file
                + "; set -Dricemath.combinatorics.lib=/path/to/" + file
                + " or RICEMATH_COMBINATORICS_LIB. " + error.getMessage());
            failure.initCause(error);
            throw failure;
        }
    }
}
