package com.ricemath.combinatorics;

/** A rejected call. The kind, name and reason preserve the C error detail. */
public final class CombinatoricsException extends RuntimeException {
    private static final long serialVersionUID = 1L;

    /** The error kinds of the C library. */
    public enum Kind {
        /** An argument breaks its input rule. */ INVALID_INPUT,
        /** A buffer or input has the wrong length. */ LENGTH,
        /** A result does not fit. */ OVERFLOW,
        /** A required pointer is null. */ NULL_POINTER,
        /** The native library reports an internal failure. */ INTERNAL
    }
    /** The C error kind. */
    private final Kind kind;
    /** The C argument or function. */
    private final String name;
    /** The C error rule. */
    private final String reason;

    CombinatoricsException(Kind kind, String name, String reason) {
        super(kind + ": " + name + ": " + reason);
        this.kind = kind;
        this.name = name;
        this.reason = reason;
    }
    /** Return the error kind, for example INVALID_INPUT for duplicate labels.
     * @return the kind
     */
    public Kind kind() { return kind; }
    /** Return the C argument or function name, for example "permutation".
     * @return the name
     */
    public String name() { return name; }
    /** Return the C rule, for example the rule broken by duplicate labels.
     * @return the reason
     */
    public String reason() { return reason; }
}
