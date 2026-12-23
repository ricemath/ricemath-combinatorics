/* Own declarations of the Excel C API that the XLL uses.
 * Interface facts only, written from the public C API reference. 64-bit Windows only. */
#ifndef RICEMATH_XLL_ABI_H
#define RICEMATH_XLL_ABI_H

#include <stddef.h>
#include <stdint.h>

#if !defined(_WIN64)
#error "The XLL is for 64-bit Windows only."
#endif

/* A character of an Excel string: 16 bits. A string is counted: item 0 is the length. */
typedef uint16_t XCHAR;

typedef struct XLOPER12 XLOPER12;

struct XLOPER12 {
    union {
        double num;
        XCHAR *str;
        int32_t xbool;
        int32_t err;
        int32_t w;
        struct {
            XLOPER12 *lparray;
            int32_t rows;
            int32_t columns;
        } array;
        /* Padding: the largest documented member (reference, big data) has 16 bytes. */
        unsigned char reserved[16];
    } val;
    uint32_t xltype;
};

/* Size: the union has 16 bytes (8 byte alignment), xltype follows at offset 16, and the
 * structure ends at 20 plus 4 bytes of tail padding to the 8 byte alignment: 24 bytes. */
_Static_assert(sizeof(XLOPER12) == 24U, "XLOPER12 must have 24 bytes on 64-bit Windows");
_Static_assert(offsetof(XLOPER12, xltype) == 16U, "xltype must be at offset 16");

/* Type codes. */
enum {
    xltypeNum = 0x0001,
    xltypeStr = 0x0002,
    xltypeBool = 0x0004,
    xltypeRef = 0x0008,
    xltypeErr = 0x0010,
    xltypeMulti = 0x0040,
    xltypeMissing = 0x0080,
    xltypeNil = 0x0100,
    xltypeSRef = 0x0400,
    xltypeInt = 0x0800
};

/* Error codes. */
enum {
    xlerrNull = 0,
    xlerrDiv0 = 7,
    xlerrValue = 15,
    xlerrRef = 23,
    xlerrName = 29,
    xlerrNum = 36,
    xlerrNA = 42
};

/* Return codes of Excel12v. */
enum { xlretSuccess = 0, xlretFailed = 32 };

/* A function number with this bit is a special number. */
enum { xlSpecial = 0x4000 };

/* Function numbers. */
enum {
    xlfRegister = 149,
    xlFree = 0 | xlSpecial,
    xlCoerce = 2 | xlSpecial,
    xlGetName = 9 | xlSpecial
};

/* The host callback: Excel exports it as MdCallBack12 (calling convention of 64-bit Windows). */
typedef int (*Excel12vProc)(int xlfn, int count, XLOPER12 **opers, XLOPER12 *result);

#endif
