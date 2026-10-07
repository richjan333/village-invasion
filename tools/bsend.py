#!/usr/bin/env python3
# Send Python to the running Blender MCP add-on (127.0.0.1:9876, headless Blender on this machine).
# usage: bsend.py file.py  |  echo 'code' | bsend.py     The code can set `result = ...` (JSON-able) and print().
import socket, json, sys
code = open(sys.argv[1]).read() if len(sys.argv) > 1 else sys.stdin.read()
s = socket.create_connection(("127.0.0.1", 9876), timeout=900)
s.sendall(json.dumps({"type": "execute", "code": code, "strict_json": False}).encode() + b"\x00")
buf = b""
while not buf.endswith(b"\x00"):
    d = s.recv(65536)
    if not d: break
    buf += d
r = json.loads(buf.rstrip(b"\x00"))
print(json.dumps(r, indent=1, ensure_ascii=False)[:6000])
