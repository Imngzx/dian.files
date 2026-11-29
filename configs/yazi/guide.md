# Yazi guide

## Archive keybindings

Select one or more files, then use:

| Keys | Action |
| --- | --- |
| `c`, `a` | Compress selected files with `compress.yazi` |
| `c`, `x` | Extract selected archives with `lin-decompress.yazi` |

The keys are pressed in sequence, not simultaneously.

## Compress files

1. Select files or directories.
2. Press `c`, then `a`.
3. Enter an archive name with a supported extension.

Supported output formats include:

- `.zip`
- `.7z`
- `.rar`
- `.tar`
- `.tar.gz`
- `.tar.xz`
- `.tar.bz2`
- `.tar.zst`
- `.tar.lz4`
- `.tar.lha`

The extension determines the archive format. If no extension is entered, the compression plugin uses ZIP by default. It also supports password protection, filename/header encryption, and compression-level options through plugin flags.

## Extract archives

1. Select one or more archives.
2. Press `c`, then `x`.
3. Choose the output directory when prompted.
4. Enter a password if the archive requires one.

`lin-decompress.yazi` uses specialized tools when available and falls back to `7z` for other archive types. It supports ZIP, 7z, RAR, TAR, gzip, bzip2, xz, zstd, lz4, lzma, and related formats.

## Dependencies

Required:

- `7z`
- `tar`
- `file`

Optional format-specific tools:

- `unrar`
- `gzip`
- `bzip2`
- `xz`
- `zstd`
- `lz4`
- `lzma`
- `lzop`
- `lzip`

Install missing tools through the system package manager. On Arch Linux, `7z` is provided by the `7zip` package.

## Plugin maintenance

Plugins are pinned in `package.toml`. Restore them after deploying this configuration with:

```sh
ya pkg install
```

The repository's Yazi installer links this directory to `~/.config/yazi`.
