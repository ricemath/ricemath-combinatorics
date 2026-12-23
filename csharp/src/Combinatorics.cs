using System.Text;

namespace RiceMath.Combinatorics;

/// <summary>Ranking, listing and counting of small combinatorial objects. All labels, lengths and ranks are
/// dimensionless whole numbers. Positions and ranks start at zero. This library needs a 64-bit process.</summary>
public static unsafe class Combinatorics
{
    static Combinatorics()
    {
        if (nuint.Size != 8)
        {
            throw new PlatformNotSupportedException("RiceMath.Combinatorics needs a 64-bit process.");
        }

        Native.Init();
    }

    /// <summary>The lexicographic rank of a permutation of 0 to n - 1.</summary>
    /// <param name="p">The permutation.</param>
    /// <returns>The rank.</returns>
    public static U128 PermutationRank(ReadOnlySpan<ulong> p)
    {
        nuint[] a = In(p);
        U128 o;
        Detail d;
        fixed (nuint* pa = a)
        {
            Check(Native.PermutationRank(pa, (nuint)p.Length, &o, &d), &d);
        }

        return o;
    }

    /// <summary>The permutation of n labels with the given rank.</summary>
    /// <param name="rank">The rank.</param>
    /// <param name="n">The number of labels.</param>
    /// <returns>The permutation.</returns>
    public static ulong[] PermutationUnrank(U128 rank, int n)
    {
        nuint[] o = Out(n);
        Detail d;
        fixed (nuint* po = o)
        {
            Check(Native.PermutationUnrank(rank, po, (nuint)n, &d), &d);
        }

        return Take(o, n);
    }

    /// <summary>The next permutation of the items in lexicographic order.</summary>
    /// <param name="items">The items (64-bit values).</param>
    /// <returns>The next permutation, or null at the last one.</returns>
    public static ulong[]? NextPermutation(ReadOnlySpan<ulong> items)
    {
        ulong[] a = Copy(items);
        int has;
        Detail d;
        fixed (ulong* pa = a)
        {
            Check(Native.NextPermutation(pa, (nuint)items.Length, &has, &d), &d);
        }

        return has == 0 ? null : items.Length == 0 ? [] : a;
    }

    /// <summary>The inverse of a permutation.</summary>
    /// <param name="p">The permutation.</param>
    /// <returns>The inverse: result[p[i]] = i.</returns>
    public static ulong[] Inverse(ReadOnlySpan<ulong> p)
    {
        nuint[] a = In(p);
        nuint[] o = Out(p.Length);
        Detail d;
        fixed (nuint* pa = a, po = o)
        {
            Check(Native.Inverse(pa, (nuint)p.Length, po, (nuint)p.Length, &d), &d);
        }

        return Take(o, p.Length);
    }

    /// <summary>The product with entries p[q[i]].</summary>
    /// <param name="p">The first permutation.</param>
    /// <param name="q">The second permutation.</param>
    /// <returns>The product.</returns>
    public static ulong[] Compose(ReadOnlySpan<ulong> p, ReadOnlySpan<ulong> q)
    {
        nuint[] a = In(p);
        nuint[] b = In(q);
        nuint[] o = Out(p.Length);
        Detail d;
        fixed (nuint* pa = a, pb = b, po = o)
        {
            Check(Native.Compose(pa, (nuint)p.Length, pb, (nuint)q.Length, po, (nuint)p.Length, &d), &d);
        }

        return Take(o, p.Length);
    }

    /// <summary>The number of inversions of a permutation.</summary>
    /// <param name="p">The permutation.</param>
    /// <returns>The number of pairs i before j with p[i] greater than p[j].</returns>
    public static ulong Inversions(ReadOnlySpan<ulong> p)
    {
        nuint[] a = In(p);
        ulong o;
        Detail d;
        fixed (nuint* pa = a)
        {
            Check(Native.Inversions(pa, (nuint)p.Length, &o, &d), &d);
        }

        return o;
    }

    /// <summary>Whether a permutation is even.</summary>
    /// <param name="p">The permutation.</param>
    /// <returns>True when the inversion count is even.</returns>
    public static bool IsEven(ReadOnlySpan<ulong> p)
    {
        nuint[] a = In(p);
        int o;
        Detail d;
        fixed (nuint* pa = a)
        {
            Check(Native.IsEven(pa, (nuint)p.Length, &o, &d), &d);
        }

        return o != 0;
    }

    /// <summary>The cycle lengths of a permutation, largest first.</summary>
    /// <param name="p">The permutation.</param>
    /// <returns>The cycle lengths.</returns>
    public static ulong[] CycleType(ReadOnlySpan<ulong> p)
    {
        nuint[] a = In(p);
        nuint[] o = Out(p.Length);
        nuint count;
        Detail d;
        fixed (nuint* pa = a, po = o)
        {
            Check(Native.CycleType(pa, (nuint)p.Length, po, (nuint)p.Length, &count, &d), &d);
        }

        return Take(o, (int)count);
    }

    /// <summary>The order of a permutation: the least positive power that gives the identity.</summary>
    /// <param name="p">The permutation.</param>
    /// <returns>The order.</returns>
    public static U128 Order(ReadOnlySpan<ulong> p)
    {
        nuint[] a = In(p);
        U128 o;
        Detail d;
        fixed (nuint* pa = a)
        {
            Check(Native.Order(pa, (nuint)p.Length, &o, &d), &d);
        }

        return o;
    }

    /// <summary>The rank of an increasing subset of 0 to n - 1.</summary>
    /// <param name="n">The number of labels.</param>
    /// <param name="items">The subset.</param>
    /// <returns>The rank.</returns>
    public static U128 CombinationRank(ulong n, ReadOnlySpan<ulong> items)
    {
        nuint[] a = In(items);
        U128 o;
        Detail d;
        fixed (nuint* pa = a)
        {
            Check(Native.CombinationRank((nuint)n, pa, (nuint)items.Length, &o, &d), &d);
        }

        return o;
    }

    /// <summary>The subset of k labels below n with the given rank.</summary>
    /// <param name="n">The number of labels.</param>
    /// <param name="rank">The rank.</param>
    /// <param name="k">The subset size.</param>
    /// <returns>The subset.</returns>
    public static ulong[] CombinationUnrank(ulong n, U128 rank, int k)
    {
        nuint[] o = Out(k);
        Detail d;
        fixed (nuint* po = o)
        {
            Check(Native.CombinationUnrank((nuint)n, rank, po, (nuint)k, &d), &d);
        }

        return Take(o, k);
    }

    /// <summary>The next increasing subset in lexicographic order.</summary>
    /// <param name="n">The number of labels.</param>
    /// <param name="items">The subset.</param>
    /// <returns>The next subset, or null at the last one.</returns>
    public static ulong[]? NextCombination(ulong n, ReadOnlySpan<ulong> items)
    {
        nuint[] a = In(items);
        int has;
        Detail d;
        fixed (nuint* pa = a)
        {
            Check(Native.NextCombination((nuint)n, pa, (nuint)items.Length, &has, &d), &d);
        }

        return has == 0 ? null : Take(a, items.Length);
    }

    /// <summary>The binary Gray code of a value.</summary>
    /// <param name="value">The value (64 bits).</param>
    /// <returns>The Gray code.</returns>
    public static ulong GrayEncode(ulong value)
    {
        ulong o;
        Detail d;
        Check(Native.GrayEncode(value, &o, &d), &d);
        return o;
    }

    /// <summary>The value of a binary Gray code.</summary>
    /// <param name="code">The Gray code.</param>
    /// <returns>The value.</returns>
    public static ulong GrayDecode(ulong code)
    {
        ulong o;
        Detail d;
        Check(Native.GrayDecode(code, &o, &d), &d);
        return o;
    }

    /// <summary>The rank of a set partition given as a restricted growth string.</summary>
    /// <param name="growth">The growth string, at most 25 items.</param>
    /// <returns>The rank.</returns>
    public static U128 SetPartitionRank(ReadOnlySpan<ulong> growth)
    {
        nuint[] a = In(growth);
        U128 o;
        Detail d;
        fixed (nuint* pa = a)
        {
            Check(Native.SetPartitionRank(pa, (nuint)growth.Length, &o, &d), &d);
        }

        return o;
    }

    /// <summary>The growth string of n items with the given rank.</summary>
    /// <param name="rank">The rank.</param>
    /// <param name="n">The number of items.</param>
    /// <returns>The growth string.</returns>
    public static ulong[] SetPartitionUnrank(U128 rank, int n)
    {
        nuint[] o = Out(n);
        Detail d;
        fixed (nuint* po = o)
        {
            Check(Native.SetPartitionUnrank(rank, po, (nuint)n, &d), &d);
        }

        return Take(o, n);
    }

    /// <summary>The next growth string.</summary>
    /// <param name="growth">The growth string.</param>
    /// <returns>The next growth string, or null at the last one.</returns>
    public static ulong[]? NextSetPartition(ReadOnlySpan<ulong> growth)
    {
        nuint[] a = In(growth);
        int has;
        Detail d;
        fixed (nuint* pa = a)
        {
            Check(Native.NextSetPartition(pa, (nuint)growth.Length, &has, &d), &d);
        }

        return has == 0 ? null : Take(a, growth.Length);
    }

    /// <summary>The next integer partition. The input is the active descending positive parts.</summary>
    /// <param name="parts">The parts.</param>
    /// <returns>The next partition, or null at the last one.</returns>
    public static ulong[]? NextIntegerPartition(ReadOnlySpan<ulong> parts)
    {
        ulong total = 0;
        ulong previous = ulong.MaxValue;
        foreach (ulong part in parts)
        {
            if (part == 0 || part > previous)
            {
                throw new CombinatoricsException(ErrorKind.InvalidInput, "parts", "must be positive and descending");
            }

            if (part > int.MaxValue - total)
            {
                throw new CombinatoricsException(ErrorKind.Overflow, "parts", "the sum must fit an array length");
            }

            total += part;
            previous = part;
        }

        nuint[] a = new nuint[Math.Max(1, (int)total)];
        for (int i = 0; i < parts.Length; i++)
        {
            a[i] = (nuint)parts[i];
        }

        nuint newLen;
        int has;
        Detail d;
        fixed (nuint* pa = a)
        {
            Check(Native.NextIntegerPartition(pa, (nuint)total, (nuint)parts.Length, &newLen, &has, &d), &d);
        }

        return has == 0 ? null : Take(a, (int)newLen);
    }

    /// <summary>The start of the least rotation of the items.</summary>
    /// <param name="items">The items (64-bit values).</param>
    /// <returns>The start position; zero for an empty list.</returns>
    public static ulong LeastRotation(ReadOnlySpan<ulong> items)
    {
        ulong[] a = Copy(items);
        nuint o;
        Detail d;
        fixed (ulong* pa = a)
        {
            Check(Native.LeastRotation(pa, (nuint)items.Length, &o, &d), &d);
        }

        return o;
    }

    /// <summary>The next necklace over k symbols.</summary>
    /// <param name="k">The alphabet size, at least 1.</param>
    /// <param name="items">The necklace word.</param>
    /// <returns>The next necklace, or null at the last one.</returns>
    public static ulong[]? NextNecklace(ulong k, ReadOnlySpan<ulong> items)
    {
        nuint[] a = In(items);
        int has;
        Detail d;
        fixed (nuint* pa = a)
        {
            Check(Native.NextNecklace((nuint)k, pa, (nuint)items.Length, &has, &d), &d);
        }

        return has == 0 ? null : Take(a, items.Length);
    }

    /// <summary>The number of necklaces of length n over k symbols.</summary>
    /// <param name="n">The length.</param>
    /// <param name="k">The number of symbols.</param>
    /// <returns>The count.</returns>
    public static U128 NecklaceCount(ulong n, ulong k)
    {
        U128 o;
        Detail d;
        Check(Native.NecklaceCount((nuint)n, (nuint)k, &o, &d), &d);
        return o;
    }

    /// <summary>The number of bracelets of length n over k symbols.</summary>
    /// <param name="n">The length.</param>
    /// <param name="k">The number of symbols.</param>
    /// <returns>The count.</returns>
    public static U128 BraceletCount(ulong n, ulong k)
    {
        U128 o;
        Detail d;
        Check(Native.BraceletCount((nuint)n, (nuint)k, &o, &d), &d);
        return o;
    }

    /// <summary>The Pruefer code of a tree with n vertices.</summary>
    /// <param name="n">The number of vertices, at least 2.</param>
    /// <param name="edges">The edges as a flat list of vertex pairs.</param>
    /// <returns>The code with n - 2 labels.</returns>
    public static ulong[] PruferEncode(int n, ReadOnlySpan<ulong> edges)
    {
        if (n < 2)
        {
            throw new CombinatoricsException(ErrorKind.InvalidInput, "n", "must be at least two");
        }

        nuint[] a = In(edges);
        nuint[] work = Out(n);
        nuint[] o = Out(n - 2);
        Detail d;
        fixed (nuint* pa = a, pw = work, po = o)
        {
            Check(Native.PruferEncode((nuint)n, pa, (nuint)edges.Length, pw, (nuint)n, po, (nuint)(n - 2), &d), &d);
        }

        return Take(o, n - 2);
    }

    /// <summary>The edges of the tree of a Pruefer code.</summary>
    /// <param name="code">The code. The tree has code.Length + 2 vertices.</param>
    /// <returns>The edges as a flat list of vertex pairs.</returns>
    public static ulong[] PruferDecode(ReadOnlySpan<ulong> code)
    {
        if (code.Length > (int.MaxValue / 2) - 1)
        {
            throw new CombinatoricsException(ErrorKind.Overflow, "code", "the edge count must fit an array length");
        }

        int n = code.Length + 2;
        int len = 2 * (n - 1);
        nuint[] a = In(code);
        nuint[] work = Out(n);
        nuint[] o = Out(len);
        Detail d;
        fixed (nuint* pa = a, pw = work, po = o)
        {
            Check(Native.PruferDecode(pa, (nuint)code.Length, pw, (nuint)n, po, (nuint)len, &d), &d);
        }

        return Take(o, len);
    }

    private static nuint[] In(ReadOnlySpan<ulong> s)
    {
        nuint[] a = new nuint[Math.Max(1, s.Length)];
        for (int i = 0; i < s.Length; i++)
        {
            a[i] = (nuint)s[i];
        }

        return a;
    }

    private static ulong[] Copy(ReadOnlySpan<ulong> s)
    {
        ulong[] a = new ulong[Math.Max(1, s.Length)];
        s.CopyTo(a);
        return a;
    }

    private static nuint[] Out(int n)
    {
        if (n < 0)
        {
            throw new CombinatoricsException(ErrorKind.InvalidInput, "n", "must not be negative");
        }

        return new nuint[Math.Max(1, n)];
    }

    private static ulong[] Take(nuint[] a, int n)
    {
        ulong[] r = new ulong[n];
        for (int i = 0; i < n; i++)
        {
            r[i] = a[i];
        }

        return r;
    }

    private static string Text(byte* p, int max)
    {
        int n = 0;
        while (n < max && p[n] != 0)
        {
            n++;
        }

        return Encoding.UTF8.GetString(p, n);
    }

    private static void Check(int status, Detail* d)
    {
        if (status == 0)
        {
            return;
        }

        string name = Text(d->Name, 32);
        string reason = Text(d->Reason, 96);
        ErrorKind kind = status is >= 1 and <= 5 ? (ErrorKind)status : ErrorKind.Internal;
        throw new CombinatoricsException(kind, name, reason);
    }
}
