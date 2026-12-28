<?php

declare(strict_types=1);

namespace RiceMath\Combinatorics;

/** Loads the C library once and keeps the FFI object. */
final class Library
{
    private static ?\FFI $ffi = null;

    /** The file name of the C library on this platform. */
    public static function fileName(): string
    {
        return match (PHP_OS_FAMILY) {
            'Windows' => 'ricemath_combinatorics_capi.dll',
            'Darwin' => 'libricemath_combinatorics_capi.dylib',
            default => 'libricemath_combinatorics_capi.so',
        };
    }

    /** The FFI object. Order: RICEMATH_COMBINATORICS_LIB, then php/lib/, then the system search. */
    public static function ffi(): \FFI
    {
        if (self::$ffi !== null) {
            return self::$ffi;
        }
        $declarations = file_get_contents(__DIR__ . '/declarations.h');
        if ($declarations === false) {
            throw new CombinatoricsException(ErrorKind::LIBRARY, 'declarations.h', 'the file cannot be read');
        }
        $name = self::fileName();
        $candidates = [];
        $env = getenv('RICEMATH_COMBINATORICS_LIB');
        if ($env !== false && $env !== '') {
            $candidates[] = ['RICEMATH_COMBINATORICS_LIB', $env];
        }
        $candidates[] = ['php/lib', dirname(__DIR__) . '/lib/' . $name];
        $candidates[] = ['system search', $name];
        $tried = [];
        foreach ($candidates as [$label, $path]) {
            if ($label !== 'system search' && !is_file($path)) {
                $tried[] = $label . ' (' . $path . '): no such file';
                continue;
            }
            try {
                self::$ffi = \FFI::cdef($declarations, $path);
                return self::$ffi;
            } catch (\FFI\Exception $error) {
                $tried[] = $label . ' (' . $path . '): ' . $error->getMessage();
            }
        }
        throw new CombinatoricsException(
            ErrorKind::LIBRARY,
            'RICEMATH_COMBINATORICS_LIB',
            'the C library was not loaded. Tried: ' . implode('; ', $tried)
            . '. Check that ffi.enable is 1 or preload.',
        );
    }
}
