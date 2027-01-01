"""Checks for app/vphoned.py and the tools that use it, against a fake guest. No phone, no QEMU.

    python tools/test_tools.py
"""
import importlib.util, io, json, os, socketserver, sys, tempfile, threading, unittest
from contextlib import redirect_stderr, redirect_stdout
from unittest.mock import Mock, patch

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "app"))
sys.path.insert(0, HERE)
import vphoned  # noqa: E402
from _guest import process_status  # noqa: E402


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


class AppStatus(Case):
    def test_failed_or_incomplete_lookup_is_unknown(self):
        page = {"processes": [], "truncated": True, "next_cursor": "1"}
        for replies in ([TimeoutError()], [page, TimeoutError()], [page, page],
                        [{"processes": [], "truncated": True}], [{"processes": [{}]}]):
            with self.subTest(replies=replies):
                self.assertEqual(process_status(42, Mock(side_effect=replies)), (None, None))

    def test_paging_and_malformed_neighbours(self):
        first = {"processes": [{}], "cursor": "0", "next_cursor": "1", "truncated": True}
        target = {"pid": 42}
        last = {"processes": [target], "cursor": "1", "truncated": False}
        rpc = Mock(side_effect=[first, last])
        self.assertEqual(process_status(42, rpc), (True, target))
        self.assertEqual(rpc.call_args.args[1]["cursor"], "1")
        self.assertEqual(process_status(43, Mock(return_value=last)), (False, None))

    def test_try_app_checks_the_last_second(self):
        tool = load("try-app")
        directory = self.tmp()
        ipa = os.path.join(directory, "test.ipa")
        with open(ipa, "wb") as f:
            f.write(b"zip")
        found = {"processes": [{"pid": 42}]}
        for seconds, pages, expected in [(4, [found], True), (7, [found, {"processes": []}], False),
                                         (7, [found, TimeoutError()], None)]:
            argv = ["try-app.py", ipa, "--out", directory, "--seconds", str(seconds), "--bundle", "test"]
            with self.subTest(seconds=seconds, expected=expected), patch.object(sys, "argv", argv), \
                    patch.object(tool, "vphoned") as guest, patch.object(tool.time, "sleep"), redirect_stdout(io.StringIO()):
                guest.rpc.side_effect = [{}, {}, {}, {"pid": 42}, *pages]
                self.assertEqual(tool.main(), 1 if expected is None else 0)
                with open(os.path.join(directory, "test.json")) as f:
                    result = json.load(f)
                self.assertIs(result["alive_at_end"], expected)
                self.assertEqual(result.get("died_after_seconds"), seconds if expected is False else None)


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
