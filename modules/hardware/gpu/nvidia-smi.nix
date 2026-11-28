# Work around the packaged nvidia-smi's read-only mapping of PT_DYNAMIC:
# glibc writes DT_DEBUG there during startup. Remove when fixed upstream.
{
  runCommand,
  python3,
  nvidia,
}:

runCommand "nvidia-smi-writable-dynamic" { nativeBuildInputs = [ python3 ]; } ''
  mkdir -p "$out/bin"
  python3 - "${nvidia.bin}/bin/nvidia-smi" "$out/bin/nvidia-smi" <<'PY'
  import struct
  import sys
  from pathlib import Path

  data = bytearray(Path(sys.argv[1]).read_bytes())
  if data[:6] != b"\x7fELF\x02\x01":
      raise SystemExit("Expected a little-endian ELF64 nvidia-smi")
  offset = struct.unpack_from("<Q", data, 32)[0]
  size, count = struct.unpack_from("<HH", data, 54)
  headers = [
      (offset + i * size, struct.unpack_from("<IIQQQQQQ", data, offset + i * size))
      for i in range(count)
  ]
  dynamic = next(header[3] for _, header in headers if header[0] == 2)
  for position, header in headers:
      if header[0] == 1 and header[3] <= dynamic < header[3] + header[6]:
          struct.pack_into("<I", data, position + 4, header[1] | 2)
  Path(sys.argv[2]).write_bytes(data)
  PY
  chmod +x "$out/bin/nvidia-smi"
''
