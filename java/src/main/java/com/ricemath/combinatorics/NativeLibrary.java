package com.ricemath.combinatorics;

import java.io.IOException;
import java.io.InputStream;
import java.lang.foreign.Arena;
import java.lang.foreign.SymbolLookup;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.StandardCopyOption;
import java.util.Locale;

final class NativeLibrary {
    private NativeLibrary() { }

    static String platform() {
        String os = System.getProperty("os.name").toLowerCase(Locale.ROOT);
        if (os.startsWith("linux")) os = "linux";
        else if (os.startsWith("mac") || os.equals("darwin")) os = "macos";
        else if (os.startsWith("windows")) os = "windows";
        String arch = System.getProperty("os.arch").toLowerCase(Locale.ROOT);
        if (arch.equals("amd64") || arch.equals("x64")) arch = "x86_64";
        else if (arch.equals("arm64")) arch = "aarch64";
        return os + "-" + arch;
    }

    private static void clean(Path directory, Path file) {
        try {
            Files.deleteIfExists(file);
            Files.deleteIfExists(directory);
        } catch (IOException error) {
            directory.toFile().deleteOnExit();
            file.toFile().deleteOnExit();
        }
    }

    // Close the lookup before deleting the file, including on Windows.
    @SuppressWarnings("restricted")
    private static SymbolLookup extract(InputStream stream, String file) throws IOException {
        Path directory = Files.createTempDirectory("ricemath-combinatorics-");
        Path extracted = directory.resolve(file);
        Arena arena = Arena.ofShared();
        try {
            Files.copy(stream, extracted, StandardCopyOption.REPLACE_EXISTING);
            SymbolLookup lookup = SymbolLookup.libraryLookup(extracted, arena);
            Runtime.getRuntime().addShutdownHook(new Thread(() -> {
                try {
                    arena.close();
                } finally {
                    clean(directory, extracted);
                }
            }, "ricemath-combinatorics-cleanup"));
            return lookup;
        } catch (IOException | RuntimeException | Error error) {
            arena.close();
            clean(directory, extracted);
            throw error;
        }
    }

    // FFM needs native access; descriptors and confined buffers enforce the C contract.
    @SuppressWarnings("restricted")
    static SymbolLookup load() {
        String file = System.mapLibraryName("ricemath_combinatorics_capi");
        String platform = platform();
        String property = System.getProperty("ricemath.combinatorics.lib");
        String environment = System.getenv("RICEMATH_COMBINATORICS_LIB");
        String chosen = property != null && !property.isBlank() ? property : environment;
        try {
            if (chosen != null && !chosen.isBlank()) {
                return SymbolLookup.libraryLookup(Path.of(chosen).toAbsolutePath(), Arena.global());
            }
            try (InputStream stream = NativeLibrary.class.getResourceAsStream(
                    "/native/" + platform + "/" + file)) {
                if (stream != null) return extract(stream, file);
            }
            throw new UnsatisfiedLinkError("No jar resource native/" + platform + "/" + file);
        } catch (IOException | IllegalArgumentException | UnsatisfiedLinkError error) {
            var failure = new UnsatisfiedLinkError("Cannot load " + file + " for " + platform
                + "; set -Dricemath.combinatorics.lib=/path/to/" + file
                + " or RICEMATH_COMBINATORICS_LIB. " + error.getMessage());
            failure.initCause(error);
            throw failure;
        }
    }
}
