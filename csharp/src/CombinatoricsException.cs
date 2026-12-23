namespace RiceMath.Combinatorics;

/// <summary>The kind of an error of the C library.</summary>
public enum ErrorKind
{
    /// <summary>An input breaks its rule.</summary>
    InvalidInput = 1,

    /// <summary>A length is wrong.</summary>
    Length = 2,

    /// <summary>The result does not fit.</summary>
    Overflow = 3,

    /// <summary>A pointer was null.</summary>
    NullPointer = 4,

    /// <summary>An internal error.</summary>
    Internal = 5,
}

/// <summary>The error of a rejected call. It holds the fields of the C error detail.</summary>
public sealed class CombinatoricsException : Exception
{
    /// <summary>Creates the exception.</summary>
    /// <param name="kind">The error kind.</param>
    /// <param name="argumentName">The argument or function name from the C detail.</param>
    /// <param name="reason">The reason from the C detail.</param>
    public CombinatoricsException(ErrorKind kind, string argumentName, string reason)
        : base(kind + ": " + argumentName + ": " + reason)
    {
        Kind = kind;
        ArgumentName = argumentName;
        Reason = reason;
    }

    /// <summary>The error kind.</summary>
    public ErrorKind Kind { get; }

    /// <summary>The argument or function name.</summary>
    public string ArgumentName { get; }

    /// <summary>The reason.</summary>
    public string Reason { get; }
}
