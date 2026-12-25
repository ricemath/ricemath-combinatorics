using System.Numerics;
using System.Reflection;
using System.Runtime.InteropServices;

namespace RiceMath.Combinatorics;

/// <summary>A 128-bit unsigned integer: value = Hi * 2^64 + Lo.</summary>
/// <param name="Lo">The low 64 bits.</param>
/// <param name="Hi">The high 64 bits.</param>
[StructLayout(LayoutKind.Sequential)]
public readonly record struct U128(ulong Lo, ulong Hi)
{
    /// <summary>The value as a big integer.</summary>
    public BigInteger Value => (new BigInteger(Hi) << 64) + Lo;

    /// <summary>Makes a rank from a big integer.</summary>
    /// <param name="value">A value from 0 to 2^128 - 1.</param>
    /// <returns>The rank.</returns>
    public static U128 From(BigInteger value)
    {
        if (value.Sign < 0 || (value >> 128) != 0)
        {
            throw new CombinatoricsException(ErrorKind.InvalidInput, "rank", "must be from 0 to 2^128 - 1");
        }

        return new U128((ulong)(value & ulong.MaxValue), (ulong)(value >> 64));
    }

    /// <inheritdoc/>
    public override string ToString() => Value.ToString(System.Globalization.CultureInfo.InvariantCulture);
}

[StructLayout(LayoutKind.Sequential)]
internal unsafe struct Detail
{
    public int Kind;
    public fixed byte Name[32];
    public fixed byte Reason[96];
}

internal static unsafe partial class Native
{
    private const string Lib = "ricemath_combinatorics_capi";

    static Native()
    {
        NativeLibrary.SetDllImportResolver(typeof(Native).Assembly, Resolve);
    }

    internal static string FileName =>
        OperatingSystem.IsWindows() ? "ricemath_combinatorics_capi.dll"
        : OperatingSystem.IsMacOS() ? "libricemath_combinatorics_capi.dylib"
        : "libricemath_combinatorics_capi.so";

    internal static void Init()
    {
        // Calling this runs the static constructor, so the resolver is set.
    }

    private static IntPtr Resolve(string name, Assembly assembly, DllImportSearchPath? path)
    {
        if (name != Lib)
        {
            return IntPtr.Zero;
        }

        string? env = Environment.GetEnvironmentVariable("RICEMATH_COMBINATORICS_LIB");
        if (!string.IsNullOrEmpty(env))
        {
            if (NativeLibrary.TryLoad(env, out IntPtr h))
            {
                return h;
            }

            throw new DllNotFoundException(
                "Cannot load '" + env + "' named by RICEMATH_COMBINATORICS_LIB. Expected the file " + FileName + ".");
        }

        string packaged = Path.Combine(
            AppContext.BaseDirectory, "runtimes", RuntimeInformation.RuntimeIdentifier, "native", FileName);
        if (NativeLibrary.TryLoad(packaged, out IntPtr p))
        {
            return p;
        }

        if (NativeLibrary.TryLoad(FileName, assembly, path, out IntPtr s))
        {
            return s;
        }

        throw new DllNotFoundException(
            "Cannot find " + FileName + ". Set the environment variable RICEMATH_COMBINATORICS_LIB to its full path.");
    }

    [LibraryImport(Lib, EntryPoint = "rm_combinatorics_permutation_rank")]
    internal static partial int PermutationRank(nuint* p, nuint pLen, U128* o, Detail* d);

    [LibraryImport(Lib, EntryPoint = "rm_combinatorics_permutation_unrank")]
    internal static partial int PermutationUnrank(U128 rank, nuint* o, nuint oLen, Detail* d);

    [LibraryImport(Lib, EntryPoint = "rm_combinatorics_next_permutation")]
    internal static partial int NextPermutation(ulong* items, nuint len, int* has, Detail* d);

    [LibraryImport(Lib, EntryPoint = "rm_combinatorics_inverse")]
    internal static partial int Inverse(nuint* p, nuint pLen, nuint* o, nuint oLen, Detail* d);

    [LibraryImport(Lib, EntryPoint = "rm_combinatorics_compose")]
    internal static partial int Compose(nuint* p, nuint pLen, nuint* q, nuint qLen, nuint* o, nuint oLen, Detail* d);

    [LibraryImport(Lib, EntryPoint = "rm_combinatorics_inversions")]
    internal static partial int Inversions(nuint* p, nuint pLen, ulong* o, Detail* d);

    [LibraryImport(Lib, EntryPoint = "rm_combinatorics_is_even")]
    internal static partial int IsEven(nuint* p, nuint pLen, int* o, Detail* d);

    [LibraryImport(Lib, EntryPoint = "rm_combinatorics_cycle_type")]
    internal static partial int CycleType(nuint* p, nuint pLen, nuint* o, nuint oLen, nuint* count, Detail* d);

    [LibraryImport(Lib, EntryPoint = "rm_combinatorics_order")]
    internal static partial int Order(nuint* p, nuint pLen, U128* o, Detail* d);

    [LibraryImport(Lib, EntryPoint = "rm_combinatorics_combination_rank")]
    internal static partial int CombinationRank(nuint n, nuint* items, nuint len, U128* o, Detail* d);

    [LibraryImport(Lib, EntryPoint = "rm_combinatorics_combination_unrank")]
    internal static partial int CombinationUnrank(nuint n, U128 rank, nuint* o, nuint oLen, Detail* d);

    [LibraryImport(Lib, EntryPoint = "rm_combinatorics_next_combination")]
    internal static partial int NextCombination(nuint n, nuint* items, nuint len, int* has, Detail* d);

    [LibraryImport(Lib, EntryPoint = "rm_combinatorics_gray_encode")]
    internal static partial int GrayEncode(ulong value, ulong* o, Detail* d);

    [LibraryImport(Lib, EntryPoint = "rm_combinatorics_gray_decode")]
    internal static partial int GrayDecode(ulong code, ulong* o, Detail* d);

    [LibraryImport(Lib, EntryPoint = "rm_combinatorics_set_partition_rank")]
    internal static partial int SetPartitionRank(nuint* g, nuint len, U128* o, Detail* d);

    [LibraryImport(Lib, EntryPoint = "rm_combinatorics_set_partition_unrank")]
    internal static partial int SetPartitionUnrank(U128 rank, nuint* o, nuint oLen, Detail* d);

    [LibraryImport(Lib, EntryPoint = "rm_combinatorics_next_set_partition")]
    internal static partial int NextSetPartition(nuint* g, nuint len, int* has, Detail* d);

    [LibraryImport(Lib, EntryPoint = "rm_combinatorics_next_integer_partition")]
    internal static partial int NextIntegerPartition(
        nuint* parts, nuint partsLen, nuint len, nuint* newLen, int* has, Detail* d);

    [LibraryImport(Lib, EntryPoint = "rm_combinatorics_least_rotation")]
    internal static partial int LeastRotation(ulong* items, nuint len, nuint* o, Detail* d);

    [LibraryImport(Lib, EntryPoint = "rm_combinatorics_next_necklace")]
    internal static partial int NextNecklace(nuint k, nuint* items, nuint len, int* has, Detail* d);

    [LibraryImport(Lib, EntryPoint = "rm_combinatorics_necklace_count")]
    internal static partial int NecklaceCount(nuint n, nuint k, U128* o, Detail* d);

    [LibraryImport(Lib, EntryPoint = "rm_combinatorics_bracelet_count")]
    internal static partial int BraceletCount(nuint n, nuint k, U128* o, Detail* d);

    [LibraryImport(Lib, EntryPoint = "rm_combinatorics_prufer_encode")]
    internal static partial int PruferEncode(
        nuint n, nuint* edges, nuint eLen, nuint* work, nuint wLen, nuint* o, nuint oLen, Detail* d);

    [LibraryImport(Lib, EntryPoint = "rm_combinatorics_prufer_decode")]
    internal static partial int PruferDecode(
        nuint* code, nuint cLen, nuint* work, nuint wLen, nuint* o, nuint oLen, Detail* d);
}
