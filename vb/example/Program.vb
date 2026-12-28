Imports System
Imports RiceMath.Combinatorics

Namespace Example
    Module Example
        Sub Main()
            Dim p As ULong() = {2UL, 0UL, 1UL}
            Console.WriteLine("rank = " & Combinatorics.PermutationRank(p).ToString())
            Console.WriteLine("inverse = " & String.Join(",", Combinatorics.Inverse(p)))
            Try
                Combinatorics.PermutationRank({0UL, 0UL})
            Catch ex As CombinatoricsException
                Console.WriteLine(ex.Kind.ToString() & ": " & ex.ArgumentName)
            End Try
        End Sub
    End Module
End Namespace
