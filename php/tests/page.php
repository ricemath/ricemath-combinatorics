<?php

declare(strict_types=1);

require __DIR__ . '/bootstrap.php';

$page = (string) file_get_contents(dirname(__DIR__) . '/README.md');
check(!str_contains($page, '<!-- package: in preparation -->'), 'the page is marked as in preparation');
foreach (['## Install', '## Complete example', '## Errors', '## Functions', '## Release notes'] as $heading) {
    check(str_contains($page, "\n$heading"), "missing heading $heading");
}
foreach (['Maven Central', 'Packagist', 'NuGet', 'composer require'] as $banned) {
    check(!str_contains($page, $banned) || str_contains($page, "not on $banned"), "banned text: $banned");
}
check(preg_match('/```php\n(.*?)```\s*\nOutput:\s*\n\n```text\n(.*?)```/s', $page, $m) === 1, 'no example with output');
$file = tempnam(sys_get_temp_dir(), 'ricemath-example');
check($file !== false, 'no temporary file');
file_put_contents($file, $m[1]);
$root = dirname(__DIR__);
$command = escapeshellarg(PHP_BINARY) . ' -d ffi.enable=1 -d error_reporting=-1 ' . escapeshellarg($file)
    . ' ' . escapeshellarg($root . '/src') . ' 2>&1';
$output = (string) shell_exec($command);
unlink($file);
same($output, $m[2], 'the output of the example');
echo "page ok\n";
