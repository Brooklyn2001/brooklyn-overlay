import sys, zlib
buf = open(sys.argv[1], "rb").read(128 * 1024 * 1024)
marker = b"function getOneTimeValue"
for mg in (b"\x78\x01", b"\x78\x9c", b"\x78\xda", b"\x78\x5e"):
    st = 0
    while True:
        i = buf.find(mg, st)
        if i < 0:
            break
        st = i + 1
        try:
            out = zlib.decompressobj().decompress(buf[i:i + 8_000_064], 8_000_000)
        except Exception:
            continue
        if marker in out:
            open(sys.argv[2], "wb").write(out)
            print("controller extracted: %d bytes" % len(out))
            sys.exit(0)
sys.exit("controller_qs.qs not found")
