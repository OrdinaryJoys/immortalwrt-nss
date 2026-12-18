# curl 8.24.0 source-tree override (AX6 B83)

This directory is a byte-for-byte copy of the `net/curl` package from the
immortalwrt/packages feed at commit
`4581e7cea0c3d78454df6ec1e860953bb4f857af` (2026-12-15, "Merge Official Source"),
which contains the curl update commit
`d12888cb89033372806ae17f3369d3faa4a7cac5` (2026-12-11, "curl: update to 8.24.0"),
the same commit as in openwrt/packages.

The pinned feed commit `03d8b9d71b5e27972e4111ebe39898d093544c92` still carries
curl 8.21.0.  Adding this package directory overrides the feed package of the
same basename through `include/scan.awk` (core `package/` wins over
`feeds/packages/`), so the feed lock and all other feed packages stay
untouched.  No file content was modified relative to the source commit.

Source hashes:

```text
b857b83f882cb4edc8ac51b04af43177e21c0423c39a6e98e01166ead3f2b4d0  Makefile
aa483eb6d78a6fa4983ce9309d58b363a883bed33105f0d0a86df2999ee84e58  Config.in
28330a528521a94545fddcf31770ae57400d0e1eb7145a4346e9bbfcbcd4d63c  patches/200-no_docs_tests.patch
```

Version: `PKG_VERSION:=8.24.0`, `PKG_RELEASE:=1`,
`PKG_SOURCE:=curl-8.24.0.tar.xz` with
`PKG_HASH:=fc2186817a3966cc99567da5d7284bcd5ed0538d654a634f666ebeeeebe4b174`.
`PKG_ABI_VERSION:=4` is carried over, so `libcurl.so.4` / `libcurl-gnutls.so.4`
SONAMEs are preserved.
