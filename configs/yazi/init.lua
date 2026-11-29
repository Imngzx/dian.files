require('full-border'):setup({
  set = 'rounded',
})

require('git'):setup {
  order = 1500,
}

require("lin-decompress"):setup({
  global_tar_compressor = {
    cmd = { "-dkc" },
  },
  tar_compressors = {
    lz4 = {
      tool_name = "lz4",
      exts = { lz4 = true },
    },
    xz = {
      tool_name = "xz",
      cmd = { "-T0" },
      exts = { xz = true },
    },
    gzip = {
      tool_name = "gzip",
      exts = { gz = true },
    },
    compress = {
      tool_name = "uncompress",
      exts = { Z = true },
    },
    bzip2 = {
      tool_name = "bzip2",
      exts = { bz2 = true },
    },
    zstd = {
      tool_name = "zstd",
      cmd = { "-T0" },
      exts = { zst = true },
    },
    lzop = {
      tool_name = "lzop",
      exts = { lzo = true },
    },
    lzip = {
      tool_name = "lzip",
      exts = { lz = true },
    },
    lzma = {
      tool_name = "lzma",
      exts = { lzma = true },
    },
  },
  other_compressors = {
    rar = {
      tool_name = "unrar",
      cmd = { "x" },
      out_cmd = "-op",
      pw_cmd = "-p",
      exts = { rar = true },
    },
    default = {
      tool_name = "7z",
      cmd = { "x", "-mmt=0" },
      out_cmd = "-o",
      pw_cmd = "-p",
    },
  },
})

function Linemode:size()
  local size = self._file:size()
  local size_str = size and ya.readable_size(size) or "-"
  local padded_size = string.format("%10s", size_str)

  return ui.Line(padded_size)
end
