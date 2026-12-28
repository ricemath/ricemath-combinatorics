Imports System
Imports System.Globalization
Imports System.IO
Imports System.Numerics
Imports System.Text.RegularExpressions
Imports RiceMath.Combinatorics

Namespace RiceMath.Combinatorics.Vb.Tests
    Friend Module Program
        Private checks As Integer

        Function Main() As Integer
            Try
                Dim root As String = FindRoot()
                PageNames(root)
                Replay(root)
                Rejected()
                Console.WriteLine("vb tests ok: " & checks.ToString(CultureInfo.InvariantCulture) & " checks")
                Return 0
            Catch ex As Exception
                Console.Error.WriteLine("FAIL: " & ex.ToString())
                Return 1
            End Try
        End Function

        Private Function FindRoot() As String
            Dim dir As String = AppContext.BaseDirectory
            While dir IsNot Nothing AndAlso Not File.Exists(Path.Combine(dir, "tests", "fixtures", "values.tsv"))
                dir = Path.GetDirectoryName(dir)
            End While
            If dir Is Nothing Then Throw New InvalidOperationException("repository root not found")
            Return dir
        End Function

        Private Sub Eq(got As Object, want As Object)
            If got.ToString() <> want.ToString() Then
                Throw New InvalidOperationException(got.ToString() & " != " & want.ToString())
            End If
            checks += 1
        End Sub

        Private Function Items(text As String) As ULong()
            If text.Length = 0 Then Return New ULong() {}
            Dim parts As String() = text.Split(","c)
            Dim result(parts.Length - 1) As ULong
            For i As Integer = 0 To parts.Length - 1
                result(i) = ULong.Parse(parts(i), CultureInfo.InvariantCulture)
            Next
            Return result
        End Function

        Private Function Join(values As ULong()) As String
            Return String.Join(",", values)
        End Function

        Private Function Rank(text As String) As U128
            Return U128.From(BigInteger.Parse(text, CultureInfo.InvariantCulture))
        End Function

        ' Each function name of the page must be a method of the assembly.
        Private Sub PageNames(root As String)
            Dim page As String = File.ReadAllText(Path.Combine(root, "vb", "README.md"))
            Dim methods As New HashSet(Of String)
            For Each m As Reflection.MethodInfo In GetType(Combinatorics).GetMethods()
                methods.Add(m.Name)
            Next
            Dim count As Integer = 0
            For Each m As Match In Regex.Matches(page, "^\| `(\w+)\(", RegexOptions.Multiline)
                If Not methods.Contains(m.Groups(1).Value) Then
                    Throw New InvalidOperationException("Page names a missing function: " & m.Groups(1).Value)
                End If
                count += 1
            Next
            If count <> 24 Then Throw New InvalidOperationException("Page table has " & count.ToString(CultureInfo.InvariantCulture) & " lines")
            checks += count
        End Sub

        ' One function of each form that the C# class has: numbers only, array, structure, walk.
        Private Sub Replay(root As String)
            Dim before As Integer = checks
            For Each line As String In File.ReadAllLines(Path.Combine(root, "tests", "fixtures", "values.tsv")).Skip(2)
                If line.Length = 0 Then Continue For
                Dim row As String() = line.Split(ControlChars.Tab)
                Dim a As String = row(1)
                Dim v As String = row(3)
                Dim args As String() = a.Split(";"c)
                Select Case row(0)
                    Case "permutation_rank"
                        Dim p As ULong() = Items(a)
                        Eq(Combinatorics.PermutationRank(p), v)
                        Eq(Join(Combinatorics.PermutationUnrank(Rank(v), p.Length)), a)
                    Case "gray_encode"
                        Dim value As ULong = ULong.Parse(a, CultureInfo.InvariantCulture)
                        Dim code As ULong = Combinatorics.GrayEncode(value)
                        Eq(code, v)
                        Eq(Combinatorics.GrayDecode(code), value)
                    Case "compose"
                        Eq(Join(Combinatorics.Compose(Items(args(0)), Items(args(1)))), v)
                    Case "inversions"
                        Eq(Combinatorics.Inversions(Items(a)), v)
                    Case "necklace_count"
                        Eq(Combinatorics.NecklaceCount(ULong.Parse(args(0), CultureInfo.InvariantCulture), ULong.Parse(args(1), CultureInfo.InvariantCulture)), v)
                    Case "next_permutation"
                        Dim p As ULong() = Items(a)
                        Dim seen As New List(Of String)
                        While p IsNot Nothing
                            seen.Add(Join(p))
                            p = Combinatorics.NextPermutation(p)
                            If seen.Count > 10000 Then Throw New InvalidOperationException("Nonterminating successor")
                        End While
                        Eq(String.Join("|", seen), v)
                    Case Else
                        ' The C# tests replay the other rows.
                End Select
            Next
            If checks - before < 300 Then Throw New InvalidOperationException("Too few replay checks")
            Console.WriteLine("replay ok: " & (checks - before).ToString(CultureInfo.InvariantCulture) & " exact checks")
        End Sub

        Private Sub Rejected()
            Try
                Combinatorics.PermutationRank({0UL, 0UL})
            Catch ex As CombinatoricsException
                Eq(ex.Kind, ErrorKind.InvalidInput)
                Eq(ex.ArgumentName, "permutation")
                If ex.Reason.Length = 0 Then Throw New InvalidOperationException("Empty reason")
                Console.WriteLine("errors ok")
                Return
            End Try
            Throw New InvalidOperationException("Expected an error")
        End Sub
    End Module
End Namespace
