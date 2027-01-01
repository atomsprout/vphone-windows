"""Checks for app/vphoned.py and the tools that use it, against a fake guest. No phone, no QEMU.

    python tools/test_tools.py
"""
from hashlib import sha256
from pathlib import Path
import importlib.util, io, json, os, socketserver, sys, tempfile, threading, unittest
from contextlib import redirect_stderr, redirect_stdout
from unittest.mock import Mock, patch

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "app"))
sys.path.insert(0, HERE)
import vphoned  # noqa: E402


def load(name):
    spec = importlib.util.spec_from_file_location(name.replace("-", "_"), os.path.join(HERE, name + ".py"))
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


class Guest(socketserver.ThreadingTCPServer):
    """Speaks the bridge's "CONNECT" line, then answers each HTTP request with `reply(method, path, body)`
    as (status, body bytes, extra Content-Length to claim or None)."""
    allow_reuse_address = True
    daemon_threads = True

    def __init__(self, reply):
        self.reply = reply
        self.requests = []
        super().__init__(("127.0.0.1", 0), Handler)


class Handler(socketserver.StreamRequestHandler):
    def handle(self):
        self.rfile.readline()
        self.wfile.write(b"OK 1\n"); self.wfile.flush()
        head = b""
        while not head.endswith(b"\r\n\r\n"):
            c = self.rfile.read(1)
            if not c:
                return
            head += c
        lines = head.decode().split("\r\n")
        method, path = lines[0].split(" ")[:2]
        size = next((int(l.split(":")[1]) for l in lines if l.lower().startswith("content-length:")), 0)
        body = self.rfile.read(size) if size else b""
        self.server.requests.append((method, path, body))
        status, data, claim = self.server.reply(method, path, body)
        head = "HTTP/1.1 %d X\r\nContent-Length: %d\r\n\r\n" % (status, len(data) if claim is None else claim)
        self.wfile.write(head.encode() + data); self.wfile.flush()


class Case(unittest.TestCase):
    def serve(self, reply):
        server = Guest(reply)
        threading.Thread(target=server.serve_forever, daemon=True).start()
        self.addCleanup(server.server_close)
        self.addCleanup(server.shutdown)
        old = vphoned.PORT
        vphoned.PORT = server.server_address[1]
        self.addCleanup(setattr, vphoned, "PORT", old)
        return server

    def tmp(self):
        d = tempfile.TemporaryDirectory()
        self.addCleanup(d.cleanup)
        return d.name


class Get(Case):
    def target(self, content=b"precious"):
        path = os.path.join(self.tmp(), "target.txt")
        with open(path, "wb") as f:
            f.write(content)
        return path

    def read(self, path):
        with open(path, "rb") as f:
            return f.read()

    def test_a_refused_download_keeps_the_existing_file(self):
        self.serve(lambda m, p, b: (404, b"no such file", None))
        path = self.target()
        with self.assertRaises(RuntimeError):
            vphoned.get("/nope", path)
        self.assertEqual(self.read(path), b"precious")
        self.assertEqual(os.listdir(os.path.dirname(path)), ["target.txt"])

    def test_a_cut_short_download_keeps_the_existing_file(self):
        self.serve(lambda m, p, b: (200, b"0123456789", 100))
        path = self.target()
        with self.assertRaises(RuntimeError):
            vphoned.get("/short", path)
        self.assertEqual(self.read(path), b"precious")
        self.assertEqual(os.listdir(os.path.dirname(path)), ["target.txt"])

    def test_a_good_download_replaces_it(self):
        self.serve(lambda m, p, b: (200, b"new content", None))
        path = self.target()
        self.assertEqual(vphoned.get("/ok", path), {"saved": path})
        self.assertEqual(self.read(path), b"new content")
        self.assertEqual(os.listdir(os.path.dirname(path)), ["target.txt"])

    def test_a_good_download_creates_a_new_file(self):
        self.serve(lambda m, p, b: (200, b"abc", None))
        path = os.path.join(self.tmp(), "new.bin")
        vphoned.get("/ok", path)
        self.assertEqual(self.read(path), b"abc")


class UpdateVphoned(Case):
    def setUp(self):
        self.tool = load("update-vphoned")
        self.vm = Path(self.tmp()).resolve()
        (self.vm / ".vphoned.signed").write_bytes(b"stock")
        self.tool.ORIGINAL = sha256(b"stock").hexdigest()
        self.tool.UPDATE = sha256(b"update").hexdigest()

    def test_requires_the_phones_own_listener(self):
        folder = self.vm / "vphone-windows" / "running"
        folder.mkdir(parents=True)
        record = {"Pid": 123, "Started": "504911232000000057", "VM": str(self.vm), "Vsock": 4459}
        (folder / "123.json").write_text(json.dumps(record))
        win = Mock()
        win.processes.return_value = [123]
        win.identity.return_value = ("qemu", 57)
        env = {"APPDATA": str(self.vm), "SystemRoot": str(self.vm)}
        with patch.dict(sys.modules, {"_win": win}), patch.dict(os.environ, env), \
                patch.object(self.tool.subprocess, "check_output") as table:
            table.return_value = b"TCP 127.0.0.1:4459 0.0.0.0:0 LISTENING 321"
            with self.assertRaisesRegex(RuntimeError, "port"):
                self.tool.running_phone(self.vm)
            table.return_value = b"TCP 127.0.0.1:4459 0.0.0.0:0 LISTENING 123"
            self.assertEqual(self.tool.running_phone(self.vm), (123, 57, 4459))
            win.identity.return_value = ("qemu", 58)
            with self.assertRaisesRegex(RuntimeError, "running phone"):
                self.tool.running_phone(self.vm)

    def test_update_repeat_and_restore(self):
        tool = self.tool
        current = tool.ORIGINAL
        instance = 1
        uploads = []

        def reply(method, path, body):
            nonlocal current, instance
            if method == "PUT":
                uploads.append(body)
                return 200, b"{}", None
            if method == "GET":
                result = {"status": "ok", "api_version": 1, "instance": str(instance),
                          "binary_hash": current}
            else:
                request = json.loads(body)
                if request["method"] == "device.info":
                    result = {"boot_session_uuid": "same-boot"}
                else:
                    self.assertEqual(request["method"], "agent.apply_update")
                    current = request["params"]["sha256"]
                    self.assertEqual(current, sha256(uploads[-1]).hexdigest())
                    instance += 1
                    result = {"restarting": True}
            return 200, json.dumps(result).encode(), None

        server = self.serve(reply)
        tool.running_phone = lambda vm: (123, 57, server.server_address[1])
        tool.update_bytes = lambda path: b"update"
        with patch.dict(sys.modules, {"msvcrt": Mock()}), patch.object(tool.time, "sleep"), redirect_stdout(io.StringIO()):
            tool.update(self.vm, "release.zip")
            tool.update(self.vm, "release.zip")
            tool.update(self.vm, None)
        self.assertEqual(uploads, [b"update", b"stock"])
        self.assertEqual(current, tool.ORIGINAL)
        self.assertEqual(instance, 3)

    def test_bad_archive_is_refused_locally(self):
        path = self.vm / "VPhone-3.6.1.zip"
        path.write_bytes(b"wrong archive")
        with self.assertRaisesRegex(RuntimeError, "official"):
            self.tool.update_bytes(path)

    def test_phone_or_worker_changed_before_upload(self):
        tool = self.tool
        phone = (123, 57, 4459)
        tool.vphoned = Mock()
        tool.vphoned.rpc.return_value = {"boot_session_uuid": "boot"}
        for after, instance in [((321, 58, 4459), "a"), (phone, "b")]:
            tool.running_phone = Mock(side_effect=[phone, after])
            tool.health = Mock(side_effect=[(tool.UPDATE, "a"), (tool.UPDATE, instance)])
            with self.subTest(after=after), patch.dict(sys.modules, {"msvcrt": Mock()}):
                with self.assertRaisesRegex(RuntimeError, "changed"):
                    tool.update(self.vm, None)
                tool.vphoned.put.assert_not_called()

    def test_explicit_rejection_does_not_poll(self):
        server = self.serve(lambda m, p, b: (400, b"invalid update", None))
        with patch.object(self.tool, "health", side_effect=AssertionError("unexpected poll")):
            with self.assertRaisesRegex(RuntimeError, "HTTP 400: invalid update"):
                self.tool.apply(self.tool.UPDATE, "old")
            server.reply = lambda m, p, b: (200, b'{"error":"declined"}', None)
            with self.assertRaisesRegex(RuntimeError, "agent.apply_update: .*declined"):
                self.tool.apply(self.tool.UPDATE, "old")
        self.assertEqual(len(server.requests), 2)

    def test_fallback_is_not_success(self):
        tool = self.tool
        tool.health = lambda: (tool.ORIGINAL, "new-instance")
        with patch.object(vphoned, "rpc", return_value={"restarting": True}), patch.object(tool.time, "sleep"):
            with self.assertRaisesRegex(RuntimeError, "fallen back"):
                tool.apply(tool.UPDATE, "original-instance")

    def test_apply_timeout_checks_health_without_repeating_the_update(self):
        tool = self.tool
        tool.health = Mock(side_effect=[TimeoutError(), (tool.UPDATE, "new-instance")])
        with patch.object(vphoned, "rpc", side_effect=TimeoutError()) as rpc, \
                patch.object(tool.time, "sleep"), redirect_stderr(io.StringIO()):
            tool.apply(tool.UPDATE, "original-instance")
            rpc.assert_called_once()


class Install(Case):
    def test_a_failing_unlock_does_not_stop_the_launch(self):
        def reply(method, path, body):
            if method == "PUT":
                return 200, b"{}", None
            name = json.loads(body)["method"]
            if name == "screen.unlock":
                return 200, json.dumps({"error": {"message": "locked out"}}).encode(), None
            return 200, json.dumps({"result": {"method": name}}).encode(), None
        server = self.serve(reply)
        ipa = os.path.join(self.tmp(), "a.ipa")
        with open(ipa, "wb") as f:
            f.write(b"zip")
        out, err = io.TextIOWrapper(io.BytesIO(), encoding="utf-8"), io.StringIO()
        with redirect_stdout(out), redirect_stderr(err):
            code = vphoned.main(["install", ipa, "--launch", "com.example.app"])
        self.assertEqual(code, 0)
        called = [json.loads(b)["method"] for m, p, b in server.requests if m == "POST"]
        self.assertEqual(called, ["apps.install", "screen.unlock", "apps.launch"])


class Bench(Case):
    def test_a_failed_step_does_not_end_the_run(self):
        self.serve(lambda m, p, b: (200, json.dumps({"error": "busy"}).encode(), None))
        try:
            bench = load("bench")
        except (ImportError, OSError, AttributeError) as e:
            self.skipTest("bench.py needs Windows: %s" % e)
        r = bench.rpc("input.button", {"name": "home"})
        self.assertIn("error", r)


class CrashSummary(Case):
    def test_a_frame_without_an_image_index_is_summarized(self):
        crash = load("crash-summary")
        report = {"usedImages": [{"name": "dyld"}], "threads": [{"triggered": True, "frames": [
            {"imageIndex": 0, "symbol": "a"}, {"imageOffset": 16}]}]}
        text = "header\n" + json.dumps(report)
        crash.read = lambda path: text
        out = io.StringIO()
        with redirect_stdout(out):
            crash.summarize("x.ips")
        self.assertIn("dyld", out.getvalue())
        self.assertIn("0x10", out.getvalue())


class ProfileGroups(Case):
    def group(self, name):
        try:
            profile = load("profile-cpu")
        except (ImportError, OSError, AttributeError) as e:
            self.skipTest("profile-cpu.py needs Windows: %s" % e)
        return next(g for g, regex in profile.GROUPS if regex.search(name))

    def test_address_space_functions_are_not_pointer_authentication(self):
        self.assertNotEqual(self.group("address_space_ldq_le"), "pointer authentication")
        self.assertNotEqual(self.group("address_space_stl_le"), "pointer authentication")

    def test_pointer_authentication_is_still_found(self):
        for name in ("helper_pacia", "helper_autia", "pauth_computepac", "qarma5_compute"):
            self.assertEqual(self.group(name), "pointer authentication", name)


if __name__ == "__main__":
    unittest.main(verbosity=2)
