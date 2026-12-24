# Install the Go module

The module path is `ricemath.com/combinatorics`. You need Go 1.24 or newer. The module uses the
standard library only.

After the first release, add it to your module:

```sh
go get ricemath.com/combinatorics@latest
```

Before the first release, use a clone and a `replace` line in your `go.mod`:

```text
require ricemath.com/combinatorics v0.0.0
replace ricemath.com/combinatorics => ../ricemath-combinatorics/go
```

The package `ricemath.com/combinatorics/cgo` calls the C library. It needs a C compiler and the
static library of `capi/`.
