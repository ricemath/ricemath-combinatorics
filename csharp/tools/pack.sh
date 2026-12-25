#!/usr/bin/env bash
# Pack the NuGet package for this platform into target/nupkg, then replay the C# tests against the package
# from that folder only, with no library variable set. Run from the repository root.
set -euo pipefail
command -v dotnet >/dev/null 2>&1 || { echo "ERROR: dotnet is not installed; C# checks are required"; exit 1; }
export DOTNET_CLI_TELEMETRY_OPTOUT=1 DOTNET_NOLOGO=1 DOTNET_SKIP_FIRST_TIME_EXPERIENCE=1
# Arguments: [library file] [runtime id] [stage folder with runtimes/<rid>/native/, for a multi-platform pack]
NAME=$(python3 -I -c 'import sys; print("ricemath_combinatorics_capi.dll" if sys.platform == "win32" else "libricemath_combinatorics_capi.dylib" if sys.platform == "darwin" else "libricemath_combinatorics_capi.so")')
RID=${2:-$(python3 -I -c 'import platform, sys; m = platform.machine().lower(); a = "arm64" if m in ("arm64", "aarch64") else "x64"; o = "win" if sys.platform == "win32" else "osx" if sys.platform == "darwin" else "linux"; print(o + "-" + a)')}
STAGE=${3:-target/csharp/stage}
if [ -z "${3:-}" ]; then
  LIB=${1:-target/release/$NAME}
  rm -rf "$STAGE"
  mkdir -p "$STAGE/runtimes/$RID/native"
  cp "$LIB" "$STAGE/runtimes/$RID/native/"
fi
STAGE=$(cd "$STAGE" && pwd)
VERSION=$(sed -n 's/^version = "\([^"]*\)"/\1/p' Cargo.toml | head -n 1)
rm -rf target/nupkg target/csharp/packages
dotnet restore csharp/src/RiceMath.Combinatorics.csproj --source /nonexistent --verbosity quiet
dotnet pack csharp/src/RiceMath.Combinatorics.csproj --no-restore --configuration Release -p:NativeStage="$STAGE" --output target/nupkg --verbosity quiet
PACKAGE=target/nupkg/RiceMath.Combinatorics.$VERSION.nupkg
test -s "$PACKAGE" || { echo "ERROR: $PACKAGE is missing: the package version is not the version of Cargo.toml"; exit 1; }
LISTING=$(python3 -I -m zipfile -l "$PACKAGE")
for need in "runtimes/$RID/native/" README.md; do
  echo "$LISTING" | grep -q "$need" || { echo "ERROR: package has no $need"; exit 1; }
done
NUSPEC=$(python3 -I -c 'import sys, zipfile; z = zipfile.ZipFile(sys.argv[1]); print(z.read([n for n in z.namelist() if n.endswith(".nuspec")][0]).decode())' "$PACKAGE")
for need in "<version>$VERSION</version>" '<license type="expression">MIT OR Apache-2.0</license>' '<readme>README.md</readme>' '<repository type="git" url="https://github.com/ricemath/ricemath-combinatorics"'; do
  echo "$NUSPEC" | grep -qF "$need" || { echo "ERROR: package metadata lacks $need"; exit 1; }
done
if echo "$NUSPEC" | grep -q '<dependency '; then echo "ERROR: package has a dependency"; exit 1; fi
REPLAY=csharp/replay/RiceMath.Combinatorics.Replay.csproj
dotnet restore "$REPLAY" --source "$PWD/target/nupkg" --verbosity quiet
dotnet build "$REPLAY" --no-restore --verbosity quiet -warnaserror
env -u RICEMATH_COMBINATORICS_LIB dotnet run --project "$REPLAY" --no-build --no-restore
