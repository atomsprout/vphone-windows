#!/usr/bin/env python3
"""Update the cached control service on a running test copy of a phone.

    python tools/update-vphoned.py --vm PHONE_COPY --zip VPhone-3.6.1.zip
    python tools/update-vphoned.py --vm PHONE_COPY --restore

Use the same APPDATA as the launcher. Supply the official local release ZIP
from Lakr233/vphone-cli. Only the Windows maker's known 2.20.0 build and
the 3.6.1 update are accepted. The service restarts and the phone keeps running.
This checks the running instance. To check the cache, compare the binary_hash
in /v1/health after a cold start. Restoring the original service from the phone
folder does not undo settings the service may have changed.
"""
import argparse
import hashlib
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import time
import zipfile

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / 'app'))
import vphoned  # noqa: E402

ORIGINAL = '8ab2b398f165b9125dcef973073574a5e7614b042f1c28b2a11faaa28773646c'
ARCHIVE = '8f9df7c6841af87eca709a245805c44873adc7d8028f45b21c89273894e56feb'
UPDATE = '3f1717a8b53cf25f963cdbe3a937c4cc53cf00568e37442f52e53abe25b7ad03'
MEMBER = 'VPhone.bundle/Contents/Resources/guest-resources/vphoned'


def update_bytes(path):
    with path.open('rb') as source:
        if os.fstat(source.fileno()).st_size != 61294624 or hashlib.sha256(source.read()).hexdigest() != ARCHIVE:
            raise RuntimeError('Expected the official VPhone-3.6.1.zip')
        with zipfile.ZipFile(source) as package:
            data = package.read(MEMBER)
    if hashlib.sha256(data).hexdigest() != UPDATE:
        raise RuntimeError('Unexpected vphoned binary in the ZIP')
    return data


def running_phone(vm):
    """Match the launcher record to the live QEMU process and its loopback listener."""
    import _win

    folder = Path(os.environ['APPDATA']) / 'vphone-windows' / 'running'
    matches = []
    for pid in _win.processes():
        record = folder / f'{pid}.json'
        if not record.is_file():
            continue
        info = json.loads(record.read_text(encoding='utf-8-sig'))
        if info['Pid'] != pid or Path(info['VM']).resolve() != vm:
            continue
        # The launcher stores UTC DateTime ticks. Win32 FILETIME starts in 1601.
        _, created = _win.identity(pid)
        if int(info['Started']) == created + 504911232000000000:
            matches.append((pid, created, int(info['Vsock'])))
    if len(matches) != 1:
        raise RuntimeError('Expected one running phone for --vm. Check the folder and launcher APPDATA.')
    pid, created, port = matches[0]
    netstat = Path(os.environ['SystemRoot']) / 'System32' / 'netstat.exe'
    table = subprocess.check_output([netstat, '-ano', '-p', 'tcp'], timeout=15)
    endpoint = f'127.0.0.1:{port}'.encode()
    owners = set()
    for line in table.splitlines():
        row = line.split()
        if len(row) == 5 and row[1] == endpoint and row[2] == b'0.0.0.0:0':
            owners.add(int(row[-1]))
    if owners != {pid}:
        raise RuntimeError('The phone does not own its control port')
    return pid, created, port


def health():
    _, reply = vphoned.http('GET', '/v1/health', timeout=5)
    if (not isinstance(reply, dict) or reply.get('status') != 'ok' or reply.get('api_version') != 1
            or not reply.get('instance') or not reply.get('binary_hash')):
        raise RuntimeError('Could not identify the running service')
    return reply['binary_hash'], reply['instance']


def boot_session():
    info = vphoned.rpc('device.info')
    if not isinstance(info, dict) or not info.get('boot_session_uuid'):
        raise RuntimeError('Could not identify the current boot')
    return info['boot_session_uuid']


def apply(target, previous):
    # The service may close the connection before sending its reply. Never repeat
    # the request on a timeout. Check the actual worker after the restart.
    try:
        reply = vphoned.rpc('agent.apply_update', {'sha256': target}, timeout=30)
    except (OSError, RuntimeError) as error:
        if str(error).startswith(('agent.apply_update:', 'HTTP 4', 'HTTP 5')):
            raise
        print(f'Checking whether the service restarted after {error}', file=sys.stderr)
    else:
        if not isinstance(reply, dict) or reply.get('restarting') is not True:
            raise RuntimeError('The service did not accept the update')
    deadline = time.monotonic() + 90
    while time.monotonic() < deadline:
        time.sleep(1)
        try:
            digest, instance = health()
        except (OSError, RuntimeError, ValueError):
            continue
        if instance != previous:
            if digest != target:
                raise RuntimeError('The service restarted with a different binary. It may have fallen back.')
            return
    raise RuntimeError('Timed out waiting for the requested service to restart. Its state is unknown.')


def update(vm, archive):
    import msvcrt

    original = vm / '.vphoned.signed'
    with original.open('rb') as source:
        # Serialize writers to the single staging slot. Closing the file releases the lock.
        msvcrt.locking(source.fileno(), msvcrt.LK_NBLCK, 1)
        data = source.read()
        if hashlib.sha256(data).hexdigest() != ORIGINAL:
            raise RuntimeError('This phone needs the original Windows maker 2.20.0 .vphoned.signed')
        if archive:
            data = update_bytes(archive)
        target = UPDATE if archive else ORIGINAL
        version = '3.6.1' if archive else '2.20.0'
        check_cache = f'After a cold start, check /v1/health for binary_hash {target}.'
        phone = running_phone(vm)
        vphoned.PORT = phone[2]
        current, instance = health()
        if current not in (ORIGINAL, UPDATE):
            raise RuntimeError('The running vphoned is not a supported build')
        if current == target:
            print(f'vphoned {version} is already running.', check_cache)
            return

        def check_target():
            if running_phone(vm) != phone or health() != (current, instance):
                raise RuntimeError('The phone or service changed. Stopped before activation.')

        session = boot_session()
        with tempfile.TemporaryDirectory() as folder:
            staged = Path(folder) / 'vphoned'
            staged.write_bytes(data)
            check_target()
            vphoned.put(staged, '/var/root/Library/Caches/vphoned.next')
        check_target()
        apply(target, instance)
        if running_phone(vm) != phone or boot_session() != session:
            raise RuntimeError('The phone changed during the restart. Could not verify the update.')
        print(f'vphoned {version} is now running on the same boot.', check_cache)


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument('--vm', required=True, type=Path, help='running phone folder')
    source = parser.add_mutually_exclusive_group(required=True)
    source.add_argument('--zip', type=Path, help='local VPhone-3.6.1.zip')
    source.add_argument('--restore', action='store_true', help='restore the original cached service')
    args = parser.parse_args()
    try:
        update(args.vm.resolve(strict=True), args.zip)
    except (OSError, RuntimeError, ValueError, KeyError, subprocess.SubprocessError, zipfile.BadZipFile) as error:
        parser.exit(1, f'Update failed: {error}\n')


if __name__ == '__main__':
    main()
