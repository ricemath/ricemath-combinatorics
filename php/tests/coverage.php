<?php

declare(strict_types=1);

require __DIR__ . '/bootstrap.php';

use RiceMath\Combinatorics\Combinatorics;

$root = dirname(__DIR__, 2);
$header = file_get_contents($root . '/capi/include/ricemath_combinatorics.h');
preg_match_all('/int32_t rm_combinatorics_(\w+)\(/', (string) $header, $found);
check(count($found[1]) > 0, 'no function name found in the C headers');
$skipped = [];
foreach (file(dirname(__DIR__) . '/not-in-this-package.tsv', FILE_IGNORE_NEW_LINES) ?: [] as $line) {
    if ($line === '' || $line[0] === '#') {
        continue;
    }
    $parts = explode("\t", $line, 2);
    check(count($parts) === 2 && $parts[1] !== '', "no reason for $line");
    $skipped[$parts[0]] = $parts[1];
}
$page = (string) file_get_contents(dirname(__DIR__) . '/README.md');
$wrapper = (string) file_get_contents(dirname(__DIR__) . '/src/Combinatorics.php');
$missing = [];
foreach ($found[1] as $name) {
    $method = lcfirst(str_replace('_', '', ucwords($name, '_')));
    if (isset($skipped[$name])) {
        echo "not in this package: $name: {$skipped[$name]}\n";
        continue;
    }
    // The wrapper must have the method and a call of the C function.
    if (!method_exists(Combinatorics::class, $method) || !str_contains($wrapper, "'$name'")) {
        $missing[] = $name;
    } elseif (!str_contains($page, "`$method(")) {
        $missing[] = "$name (no line on the page)";
    }
}
check($missing === [], 'missing functions: ' . implode(', ', $missing));
echo 'coverage ok: ', count($found[1]), " C functions\n";
