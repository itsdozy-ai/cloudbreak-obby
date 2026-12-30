"""tools/publish.py against a pretend Roblox on this machine: python3 tests/publish.py. Nothing leaves the machine."""
import email, hashlib, http.server, json, os, subprocess, sys, threading

HERE = os.path.dirname(os.path.abspath(__file__)); FILE = os.path.join(HERE, '..', 'SK8TE.rbxl'); sent = []; bad = 0
GAMES = {'11': ('Old Place', 'PRIVATE'), '12': ('Open Place', 'PUBLIC'), '13': ('Crazy Story', 'PRIVATE'), '14': ('Turned down', 'PRIVATE'), '15': ('No key', 'PRIVATE'), '16': ('Hidden', None)}


class Roblox(http.server.BaseHTTPRequestHandler):
    def log_message(self, *a): pass

    def give(self, d, code=200): self.send_response(code); self.end_headers(); self.wfile.write(json.dumps(d).encode())

    def do_GET(self):
        p = self.path
        if p.startswith('/universes/v1/places/'): return self.give({'universeId': int(p.split('/')[4]) - 900})
        if p.startswith('/assets/v1/operations/'):
            n = p.rsplit('/', 1)[1]; self.server.asked = getattr(self.server, 'asked', 0) + 1
            if self.server.asked % 3: return self.give({'operationId': n, 'done': False})
            return self.give({'done': True, 'error': {'message': 'moderated'}} if n == '914' else {'done': True, 'response': {'revisionId': '7'}})
        g = p.rsplit('/', 1)[1]
        if g not in GAMES: return self.give({'message': 'not found'}, 404)
        d = {'path': f'universes/{g}', 'displayName': GAMES[g][0], 'rootPlace': f'universes/{g}/places/9{g}', 'mobileEnabled': True}
        if GAMES[g][1]: d['visibility'] = GAMES[g][1]
        self.give(d)

    def do_PATCH(self):
        b = self.rfile.read(int(self.headers['content-length'])); n = self.path.rsplit('/', 1)[1]
        if n == '915': return self.give({'message': 'forbidden'}, 403)
        m = email.message_from_bytes(b'Content-Type: ' + self.headers['content-type'].encode() + b'\r\n\r\n' + b); parts = {x.get_param('name', header='content-disposition'): x.get_payload(decode=True) for x in m.get_payload()}
        sent.append((n, json.loads(parts['request']), hashlib.sha256(parts['fileContent']).hexdigest())); self.give({'operationId': n, 'done': False})


s = http.server.ThreadingHTTPServer(('127.0.0.1', 0), Roblox); threading.Thread(target=s.serve_forever, daemon=True).start()
env = {**os.environ, 'ROBLOX_API': f'http://127.0.0.1:{s.server_port}', 'ROBLOX_WAIT': '0.01', 'NO_PROXY': '127.0.0.1', 'no_proxy': '127.0.0.1'}


def check(what, args, code, says, sends):
    global bad
    n = len(sent); r = subprocess.run([sys.executable, os.path.join(HERE, '..', 'tools', 'publish.py'), *args], env=env, capture_output=True, text=True); t = r.stdout + r.stderr
    ok = (r.returncode != 0) == (code != 0) and says in t and len(sent) - n == sends; bad += not ok
    print('  ok   ' if ok else '  FAIL ', what, '' if ok else t)


check('only looks when no name is given', ['11'], 0, 'Nothing was sent', 0)
check('a wrong name', ['11', 'old place'], 1, 'not its name', 0)
check('a public game', ['12', 'Open Place'], 1, 'not private', 0)
check('a game that does not say who can play it', ['16', 'Hidden'], 1, 'not private', 0)
check('Crazy Story by its name', ['13', 'Crazy Story'], 1, 'Nothing goes there', 0)
check('Crazy Story by its number', ['10794994253', 'Crazy Story'], 1, 'Nothing goes there', 0)
check('a game that is not there', ['99', 'x'], 1, 'said no (404)', 0)
check('a key that may not', ['15', 'No key'], 1, 'said no (403)', 0)
check('Roblox turns the file down', ['14', 'Turned down'], 1, 'did not say that it is up', 1)
check('sends it, by the link for players', ['https://www.roblox.com/games/911/Old-Place', 'Old Place'], 0, 'Published version 7', 1)
check('sends it, by the link for creators', ['https://create.roblox.com/dashboard/creations/experiences/11/overview', 'Old Place'], 0, 'Published version 7', 1)
whole = sent[-1] == ('911', {'assetId': 911, 'assetType': 'Place', 'published': True}, hashlib.sha256(open(FILE, 'rb').read()).hexdigest()); bad += not whole
print('  ok   ' if whole else '  FAIL ', 'the file arrives whole, for the right place')
print(f'{bad} FAILED' if bad else 'all good'); sys.exit(bad > 0)
