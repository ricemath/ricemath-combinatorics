using System.Globalization;
using System.Numerics;
using System.Text.RegularExpressions;
using RiceMath.Combinatorics;

namespace RiceMath.Combinatorics.Tests;

internal static class Program
{
    private static int checks;

    private static int Main()
    {
        try
        {
            string root = FindRoot();
            Coverage(root);
            Fixtures(root);
            Errors();
            Threads();
            Console.WriteLine("csharp tests ok: " + checks + " checks");
            return 0;
        }
        catch (Exception e)
        {
            Console.Error.WriteLine("FAIL: " + e);
            return 1;
        }
    }

    private static string FindRoot()
    {
        string? dir = AppContext.BaseDirectory;
        while (dir != null && !File.Exists(Path.Combine(dir, "tests", "fixtures", "values.tsv")))
        {
            dir = Path.GetDirectoryName(dir);
        }

        return dir ?? throw new InvalidOperationException("repository root not found");
    }

    private static void Eq(object got, object want)
    {
        if (got.ToString() != want.ToString())
        {
            throw new InvalidOperationException(got + " != " + want);
        }

        checks++;
    }

    private static ulong[] List(string text) =>
        text.Length == 0 ? [] : text.Split(',').Select(ulong.Parse).ToArray();

    private static string Join(ulong[]? items) =>
        items == null ? "null" : string.Join(",", items.Select(x => x.ToString(CultureInfo.InvariantCulture)));

    private static U128 Rank(string text) => U128.From(BigInteger.Parse(text, CultureInfo.InvariantCulture));

    private static string Normalized(ulong[] edges)
    {
        var pairs = new List<string>();
        for (int i = 0; i < edges.Length; i += 2)
        {
            pairs.Add(Math.Min(edges[i], edges[i + 1]) + "-" + Math.Max(edges[i], edges[i + 1]));
        }

        pairs.Sort(StringComparer.Ordinal);
        return string.Join("|", pairs);
    }

    private static void Coverage(string root)
    {
        string header = File.ReadAllText(Path.Combine(root, "capi", "include", "ricemath_combinatorics.h"));
        string page = File.ReadAllText(Path.Combine(root, "csharp", "README.md"));
        var methods = typeof(Combinatorics).GetMethods().Select(m => m.Name).ToHashSet();
        int count = 0;
        foreach (Match m in Regex.Matches(header, @"int32_t rm_combinatorics_(\w+)\("))
        {
            string name = m.Groups[1].Value;
            string method = string.Concat(name.Split('_').Select(w => char.ToUpperInvariant(w[0]) + w[1..]));
            if (!methods.Contains(method) && !page.Contains("Unsupported: `" + name + "`:", StringComparison.Ordinal))
            {
                throw new InvalidOperationException("Missing method: " + name);
            }

            if (!page.Contains("`" + method + "(", StringComparison.Ordinal))
            {
                throw new InvalidOperationException("Missing page entry: " + method);
            }

            count++;
        }

        Eq(count, 24);
        if (!page.Contains("<!-- user-page -->", StringComparison.Ordinal)
            || !page.Contains("```text", StringComparison.Ordinal)
            || !page.Contains("catch (CombinatoricsException", StringComparison.Ordinal))
        {
            throw new InvalidOperationException("Incomplete page");
        }

        Console.WriteLine("coverage ok: " + count + " C functions");
    }

    private static void Fixtures(string root)
    {
        string[] lines = File.ReadAllLines(Path.Combine(root, "tests", "fixtures", "values.tsv"));
        int before = checks;
        foreach (string line in lines.Skip(2).Where(l => l.Length > 0))
        {
            string[] row = line.Split('\t');
            string a = row[1], v = row[3];
            string[] args = a.Split(';');
            ulong[] p;
            switch (row[0])
            {
                case "permutation_rank":
                    p = List(a);
                    Eq(Combinatorics.PermutationRank(p), v);
                    Eq(Join(Combinatorics.PermutationUnrank(Rank(v), p.Length)), a);
                    break;
                case "inverse":
                    Eq(Join(Combinatorics.Inverse(List(a))), v);
                    break;
                case "inversions":
                    Eq(Combinatorics.Inversions(List(a)), v);
                    Eq(Combinatorics.IsEven(List(a)), BigInteger.Parse(v, CultureInfo.InvariantCulture).IsEven);
                    break;
                case "cycle_type":
                    Eq(Join(Combinatorics.CycleType(List(a))), v);
                    break;
                case "order":
                    Eq(Combinatorics.Order(List(a)), v);
                    break;
                case "compose":
                    Eq(Join(Combinatorics.Compose(List(args[0]), List(args[1]))), v);
                    break;
                case "combination_rank":
                    ulong n = ulong.Parse(args[0], CultureInfo.InvariantCulture);
                    p = List(args[1]);
                    Eq(Combinatorics.CombinationRank(n, p), v);
                    Eq(Join(Combinatorics.CombinationUnrank(n, Rank(v), p.Length)), args[1]);
                    break;
                case "gray_encode":
                    ulong value = ulong.Parse(a, CultureInfo.InvariantCulture);
                    ulong code = Combinatorics.GrayEncode(value);
                    Eq(code, v);
                    Eq(Combinatorics.GrayDecode(code), value);
                    break;
                case "set_partition_rank":
                    p = List(a);
                    Eq(Combinatorics.SetPartitionRank(p), v);
                    Eq(Join(Combinatorics.SetPartitionUnrank(Rank(v), p.Length)), a);
                    break;
                case "necklace_count":
                    Eq(Combinatorics.NecklaceCount(ulong.Parse(args[0]), ulong.Parse(args[1])), v);
                    break;
                case "bracelet_count":
                    Eq(Combinatorics.BraceletCount(ulong.Parse(args[0]), ulong.Parse(args[1])), v);
                    break;
                case "least_rotation":
                    Eq(Combinatorics.LeastRotation(List(a)), v);
                    break;
                case "prufer_encode":
                    p = List(args[1]);
                    ulong[] pc = Combinatorics.PruferEncode(int.Parse(args[0]), p);
                    Eq(Join(pc), v);
                    Eq(Normalized(Combinatorics.PruferDecode(pc)), Normalized(p));
                    break;
                case "next_permutation":
                case "integer_partitions":
                case "necklaces":
                    Walk(row[0], a, args, v);
                    break;
                default:
                    throw new InvalidOperationException("Unknown fixture: " + row[0]);
            }
        }

        if (checks - before < 1000)
        {
            throw new InvalidOperationException("Too few fixture checks");
        }

        Console.WriteLine("replay ok: " + (checks - before) + " exact fixture checks");
    }

    private static void Walk(string kind, string a, string[] args, string want)
    {
        ulong[]? p = kind switch
        {
            "next_permutation" => List(a),
            "integer_partitions" => [ulong.Parse(a)],
            _ => new ulong[int.Parse(args[0])],
        };
        var seen = new List<string>();
        while (p != null)
        {
            seen.Add(Join(p));
            p = kind switch
            {
                "next_permutation" => Combinatorics.NextPermutation(p),
                "integer_partitions" => Combinatorics.NextIntegerPartition(p),
                _ => Combinatorics.NextNecklace(ulong.Parse(args[1]), p),
            };
            if (seen.Count > 10000)
            {
                throw new InvalidOperationException("Nonterminating successor");
            }
        }

        Eq(string.Join("|", seen), want);
    }

    private static void Reject(Action action, ErrorKind kind, string name)
    {
        try
        {
            action();
        }
        catch (CombinatoricsException e)
        {
            Eq(e.Kind, kind);
            Eq(e.ArgumentName, name);
            if (e.Reason.Length == 0 || !e.Message.Contains(e.Reason, StringComparison.Ordinal))
            {
                throw new InvalidOperationException("Empty reason: " + e);
            }

            return;
        }

        throw new InvalidOperationException("Expected an error for " + name);
    }

    private static void Errors()
    {
        Reject(() => Combinatorics.PermutationRank([0, 0]), ErrorKind.InvalidInput, "permutation");
        Reject(() => Combinatorics.Compose([0, 1], [0]), ErrorKind.Length, "q");
        Reject(() => Combinatorics.PruferEncode(1, []), ErrorKind.InvalidInput, "n");
        Reject(() => Combinatorics.NextIntegerPartition([1, 2]), ErrorKind.InvalidInput, "parts");
        Eq(Join(Combinatorics.PermutationUnrank(new U128(0, 0), 0)), string.Empty);
        Eq(Combinatorics.NextPermutation([]) == null, true);
        Eq(Join(Combinatorics.NextCombination(4, [0, 1])), "0,2");
        Eq(Join(Combinatorics.NextIntegerPartition([3])), "2,1");
        Console.WriteLine("errors ok");
    }

    private static void Threads()
    {
        var tasks = Enumerable.Range(0, 4).Select(t => Task.Run(() =>
        {
            for (int i = 0; i < 2000; i++)
            {
                if (Combinatorics.PermutationRank([2, 0, 1]).ToString() != "4")
                {
                    throw new InvalidOperationException("thread " + t);
                }

                try
                {
                    Combinatorics.PermutationRank([0, 0]);
                    throw new InvalidOperationException("no error");
                }
                catch (CombinatoricsException e)
                {
                    if (e.ArgumentName != "permutation")
                    {
                        throw;
                    }
                }
            }
        })).ToArray();
        Task.WaitAll(tasks);
        checks += 4;
        Console.WriteLine("threads ok");
    }
}
