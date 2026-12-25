#!/usr/bin/env bash
# Build, format-check and test the C# binding. Needs no package source. Run from the repository root.
set -euo pipefail
command -v dotnet >/dev/null 2>&1 || { echo "ERROR: dotnet is not installed; C# checks are required"; exit 1; }
LIB=$(python3 -I -c 'import pathlib, sys; name = "ricemath_combinatorics_capi.dll" if sys.platform == "win32" else "libricemath_combinatorics_capi.dylib" if sys.platform == "darwin" else "libricemath_combinatorics_capi.so"; print(pathlib.Path("target/release", name).resolve())')
PROJECT=csharp/tests/RiceMath.Combinatorics.Tests.csproj
export DOTNET_CLI_TELEMETRY_OPTOUT=1 DOTNET_NOLOGO=1 DOTNET_SKIP_FIRST_TIME_EXPERIENCE=1
dotnet restore "$PROJECT" --source /nonexistent --verbosity quiet
dotnet build "$PROJECT" --no-restore --verbosity quiet -warnaserror
dotnet format "$PROJECT" --verify-no-changes --no-restore
RICEMATH_COMBINATORICS_LIB="$LIB" dotnet run --project "$PROJECT" --no-build --no-restore
