package com.ricemath.combinatorics;

import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.ArrayList;
import java.util.List;
import java.util.concurrent.TimeUnit;
import java.util.jar.JarEntry;
import java.util.jar.JarOutputStream;
import javax.tools.ToolProvider;

/** Check loader choices and the complete user example in fresh Java processes. */
public final class Integration {
    private Integration() { }
    private static String run(String classpath, List<String> options, String environment,
            String main, String... args) throws Exception {
        var command = new ArrayList<String>();
        command.add(Path.of(System.getProperty("java.home"), "bin", "java").toString());
        command.add("--enable-native-access=ALL-UNNAMED");
        command.addAll(options);
        command.addAll(List.of("-cp", classpath, main));
        command.addAll(List.of(args));
        var builder = new ProcessBuilder(command).redirectErrorStream(true);
        builder.environment().remove("RICEMATH_COMBINATORICS_LIB");
        if (environment != null) builder.environment().put("RICEMATH_COMBINATORICS_LIB", environment);
        Process process = builder.start();
        if (!process.waitFor(10, TimeUnit.SECONDS)) {
            process.destroyForcibly();
            throw new AssertionError("Java child exceeded ten seconds");
        }
        String result = new String(process.getInputStream().readAllBytes(), StandardCharsets.UTF_8);
        if (process.exitValue() != 0) throw new AssertionError(result);
        return result.replace("\r\n", "\n");
    }
    private static void eq(String got, String expected) {
        if (!got.equals(expected)) throw new AssertionError(got + " != " + expected);
    }
    private static void add(JarOutputStream jar, String name, Path source) throws Exception {
        jar.putNextEntry(new JarEntry(name));
        Files.copy(source, jar);
        jar.closeEntry();
    }
    /** Test all loader sources and the page example.
     * @param args native library path and compiled class directory
     * @throws Exception if any check fails
     */
    public static void main(String[] args) throws Exception {
        Path library = Path.of(args[0]).toAbsolutePath();
        Path classes = Path.of(args[1]).toAbsolutePath();
        Path output = Path.of("target/java-integration");
        Files.createDirectories(output);
        String probe = "com.ricemath.combinatorics.LoaderProbe";
        String property = "-Dricemath.combinatorics.lib=" + library;
        String unavailable = output.resolve("missing").toAbsolutePath().toString();
        String emptySearch = "-Djava.library.path=" + unavailable;
        eq(run(classes.toString(), List.of(property, emptySearch), unavailable, probe), "4\n");
        eq(run(classes.toString(), List.of(emptySearch), library.toString(), probe), "4\n");
        eq(run(classes.toString(), List.of("-Dricemath.combinatorics.lib=", emptySearch),
            library.toString(), probe), "4\n");
        eq(run(classes.toString(), List.of("-Djava.library.path=" + library.getParent()), null, probe, "missing"), "missing library diagnostic ok\n");
        eq(run(classes.toString(), List.of(emptySearch), null, probe, "missing"), "missing library diagnostic ok\n");
        eq(run(classes.toString(), List.of("-Dricemath.combinatorics.lib=" + unavailable),
            library.toString(), probe, "missing"), "missing library diagnostic ok\n");

        Path packed = output.resolve("with-native.jar");
        try (var jar = new JarOutputStream(Files.newOutputStream(packed)); var files = Files.walk(classes)) {
            for (Path file : files.filter(Files::isRegularFile).sorted().toList()) {
                add(jar, classes.relativize(file).toString().replace('\\', '/'), file);
            }
            add(jar, "native/" + NativeLibrary.platform() + "/" + System.mapLibraryName("ricemath_combinatorics_capi"), library);
        }
        eq(run(packed.toString(), List.of(emptySearch), null, probe), "4\n");
        eq(run(packed.toString(), List.of("-Dricemath.combinatorics.lib=" + unavailable),
            null, probe, "missing"), "missing library diagnostic ok\n");
        eq(run(packed.toString(), List.of(emptySearch), unavailable, probe, "missing"),
            "missing library diagnostic ok\n");
        eq(run(packed.toString(), List.of("-Dos.name=UnsupportedOS", "-Dos.arch=mystery", emptySearch),
            null, probe, "unsupportedos-mystery"), "missing library diagnostic ok\n");
        Path temporary = Files.createTempDirectory(output, "extraction-").toAbsolutePath();
        eq(run(packed.toString(), List.of(emptySearch, "-Djava.io.tmpdir=" + temporary),
            null, probe), "4\n");
        try (var remaining = Files.list(temporary)) {
            if (remaining.findAny().isPresent()) throw new AssertionError("Extracted library remains");
        }
        Files.delete(temporary);
        System.out.println("loader ok: property, environment, jar, cleanup and missing diagnostics");

        String page = Files.readString(Path.of("java/README.md"));
        String source = page.split("```java\\n", 2)[1].split("```", 2)[0];
        String expected = page.split("```text\\n", 2)[1].split("```", 2)[0];
        Path example = output.resolve("Example.java");
        Files.writeString(example, source);
        int status = ToolProvider.getSystemJavaCompiler().run(null, null, null,
            "--release", "22", "-Xlint:all", "-Werror", "-cp", classes.toString(),
            "-d", output.toString(), example.toString());
        if (status != 0) throw new AssertionError("User example did not compile");
        eq(run(classes + java.io.File.pathSeparator + output,
            List.of(property), null, "Example"), expected);
        System.out.println("user page example ok");
    }
}
