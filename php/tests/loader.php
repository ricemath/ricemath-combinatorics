<?php

declare(strict_types=1);

require __DIR__ . '/bootstrap.php';

use RiceMath\Combinatorics\CombinatoricsException;
use RiceMath\Combinatorics\ErrorKind;

// Run a child with a bad library path: the exception must name what was tried.
$lib = getenv('RICEMATH_COMBINATORICS_LIB');
check($lib !== false && is_file($lib), 'RICEMATH_COMBINATORICS_LIB must name the built library');
$bad = sys_get_temp_dir() . '/ricemath-no-such-library.so';
$code = 'require ' . var_export(__DIR__ . '/bootstrap.php', true) . ';'
    . 'try { RiceMath\\Combinatorics\\Combinatorics::inverse([0]); echo "LOADED"; }'
    . 'catch (RiceMath\\Combinatorics\\CombinatoricsException $e) { echo $e->kind->name, "|", $e->getMessage(); }';
$command = escapeshellarg(PHP_BINARY) . ' -d ffi.enable=1 -r ' . escapeshellarg($code);
$output = shell_exec('RICEMATH_COMBINATORICS_LIB=' . escapeshellarg($bad) . ' ' . $command . ' 2>&1');
check(is_string($output) && str_starts_with($output, 'LIBRARY|'), 'a bad path gives the LIBRARY error: ' . (string) $output);
check(str_contains($output, 'RICEMATH_COMBINATORICS_LIB') && str_contains($output, $bad), 'the error names the variable and the path');
check(str_contains($output, 'php/lib') && str_contains($output, 'system search'), 'the error names every place tried');

// The good path loads.
$good = shell_exec('RICEMATH_COMBINATORICS_LIB=' . escapeshellarg((string) $lib) . ' ' . $command . ' 2>&1');
same($good, 'LOADED', 'the good path loads');
check(ErrorKind::LIBRARY->value === 100 && class_exists(CombinatoricsException::class), 'classes exist');
echo "loader ok\n";
