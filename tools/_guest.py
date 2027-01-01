"""Process checks shared by smoke.py and try-app.py."""


def process_status(pid, rpc):
    """Return (running, process). Only a complete list can establish that a PID is gone."""
    if not pid:
        return None, None
    seen = set()
    incomplete = False
    # Each page is a fresh snapshot. Get most phones' processes in one request.
    params = {'limit': 1000}
    while True:
        try:
            page = rpc('processes.list', params)
        except (RuntimeError, OSError, SystemExit, ValueError):
            return None, None
        if not isinstance(page, dict) or not isinstance(page.get('processes'), list):
            return None, None
        for process in page['processes']:
            if not isinstance(process, dict) or not isinstance(process.get('pid'), int):
                incomplete = True
            elif process['pid'] == pid:
                return True, process
        cursor = page.get('next_cursor')
        # Older replies may use cursor. Ignore an echoed cursor on the last page.
        if 'next_cursor' not in page and page.get('truncated') is not False:
            cursor = page.get('cursor')
        if not cursor:
            if incomplete or page.get('truncated'):
                return None, None
            return False, None
        if not isinstance(cursor, (str, int)) or cursor in seen:
            return None, None
        seen.add(cursor)
        params = {'limit': 1000, 'cursor': cursor}
