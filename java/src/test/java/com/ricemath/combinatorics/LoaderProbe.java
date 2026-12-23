package com.ricemath.combinatorics;

/** A fresh process for each native loader choice. */
public final class LoaderProbe {
    private LoaderProbe() { }
    /** Load once and report a known result, or check the load error.
     * @param args "missing" expects a loader error
     */
    public static void main(String[] args) {
        try {
            if (args.length != 0) NativeLibrary.load();
            String result = Combinatorics.permutationRank(new long[]{2, 0, 1}).toString();
            if (args.length != 0) throw new AssertionError("Unexpected load success");
            System.out.println(result);
        } catch (UnsatisfiedLinkError | ExceptionInInitializerError error) {
            if (args.length == 0) throw error;
            String message = error instanceof ExceptionInInitializerError
                ? error.getCause().getMessage() : error.getMessage();
            if (!message.contains("ricemath.combinatorics.lib")
                    || !message.contains(System.mapLibraryName("ricemath_combinatorics_capi"))) {
                throw new AssertionError(message, error);
            }
            if (args.length > 0 && !args[0].equals("missing") && !message.contains(args[0])) {
                throw new AssertionError("Missing platform: " + message, error);
            }
            System.out.println("missing library diagnostic ok");
        }
    }
}
