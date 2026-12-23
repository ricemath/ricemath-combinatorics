#!/usr/bin/env bash
# Build a dependency-free jar from a directory that contains native/<os>-<arch>/.
set -euo pipefail
cd "$(dirname "$0")/../.."
resources=$1
output=$2
classes=$(mktemp -d "$PWD/target/java-main.XXXXXX")
javac --release 22 -Xlint:all -Werror -d "$classes" $(find java/src/main/java -name '*.java' | sort)
mkdir -p "$classes/META-INF"
cp LICENSE-MIT LICENSE-APACHE NOTICE "$classes/META-INF/"
jar --create --file "$output" -C "$classes" . -C "$resources" .
