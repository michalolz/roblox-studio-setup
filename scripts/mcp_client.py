"""Private stdio client. Run with --probe, or use one JSON request per line."""
import json, os, queue, subprocess, sys, threading, time
from pathlib import Path

class Studio:
    def __init__(self):
        self.p = None
        self.seq = 0

    def close(self):
        if self.p is not None:
            self.p.stdin.close()
            try:
                self.p.wait(timeout=3)
            except subprocess.TimeoutExpired:
                self.p.terminate()
            self.p = None

    def connect(self):
        self.close()
        self.q = queue.Queue()
        launcher = Path(__file__).resolve().with_name("studio-mcp.sh")
        self.p = subprocess.Popen(["bash", str(launcher), "mcp"], stdin=subprocess.PIPE,
            stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, text=True, encoding="utf-8")
        def receive(pipe, q):
            try:
                for line in pipe:
                    try:
                        q.put(json.loads(line))
                    except ValueError:
                        continue
            finally:
                q.put(None)
        threading.Thread(target=receive, args=(self.p.stdout,self.q), daemon=True).start()
        info = self.rpc("initialize", {"protocolVersion":"2025-03-26",
            "capabilities":{}, "clientInfo":{"name":"StudioSetup","version":"1.0.0"}}, 60)
        if info.get("protocolVersion") not in {"2024-11-05","2025-03-26","2025-06-18","2025-11-25"}:
            raise RuntimeError("Check MCP protocol compatibility")
        self.send({"method":"notifications/initialized"})
        return info["serverInfo"]

    def send(self, msg):
        self.p.stdin.write(json.dumps({"jsonrpc":"2.0", **msg})+"\n")
        self.p.stdin.flush()

    def rpc(self, method, params, timeout=300):
        self.seq += 1
        self.send({"id":self.seq,"method":method,"params":params})
        end = time.monotonic()+timeout
        while True:
            try:
                msg = self.q.get(timeout=max(0,end-time.monotonic()))
            except queue.Empty:
                raise TimeoutError(method+" timed out. Check Studio before retrying.")
            if msg is None:
                raise EOFError("StudioMCP closed")
            if "method" in msg:
                if "id" in msg:
                    reply = {"result":{}} if msg["method"]=="ping" else {"error":{"code":-32601,"message":"Unsupported"}}
                    self.send({"id":msg["id"],**reply})
                continue
            if msg.get("id") != self.seq:
                continue
            if "error" in msg:
                raise RuntimeError(str(msg["error"])[:400])
            return msg["result"]

    def discover(self):
        end = time.monotonic()+180
        while True:
            page = self.rpc("tools/list",{},60)
            items = page["tools"]
            while page.get("nextCursor"):
                page = self.rpc("tools/list",{"cursor":page["nextCursor"]},60)
                items.extend(page["tools"])
            if items or time.monotonic() >= end:
                return {t["name"]:t for t in items}
            time.sleep(3)

    def call(self, name, args):
        result = self.rpc("tools/call",{"name":name,"arguments":args})
        for item in result.get("content",[]):
            if item.get("type") == "image":
                import base64,tempfile
                suffix = {"image/png":".png","image/jpeg":".jpg","image/webp":".webp"}.get(item.get("mimeType"),".bin")
                with tempfile.NamedTemporaryFile(dir=".",suffix=suffix,delete=False) as f:
                    f.write(base64.b64decode(item.pop("data"),validate=True))
                    item["saved_to"] = f.name
        return result

def emit(data):
    print(json.dumps(data),flush=True)

if __name__ == "__main__":
    os.umask(0o077)
    s = Studio()
    try:
        emit({"server":s.connect()})
        if "--probe" in sys.argv:
            sys.exit(0)
        schemas = s.discover()
        emit({"tools":list(schemas)})
        for line in sys.stdin:
            try:
                req = json.loads(line)
                if req.get("quit"):
                    break
                if req.get("reconnect") or s.p.poll() is not None:
                    emit({"server":s.connect()})
                    schemas = s.discover()
                    emit({"tools":list(schemas),"refresh_studio_id":True})
                    continue
                if "schema" in req:
                    emit(schemas[req["schema"]])
                elif req.get("refresh"):
                    schemas = s.discover()
                    emit({"tools":list(schemas)})
                else:
                    name = req["name"]
                    if name not in schemas and name != "list_roblox_studios":
                        raise ValueError("Check tool list or refresh")
                    emit(s.call(name,req.get("arguments",{})))
            except Exception as error:
                emit({"error":str(error)[:450]})
    finally:
        s.close()
