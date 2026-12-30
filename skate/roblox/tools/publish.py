"""Puts SK8TE.rbxl into a Roblox game that exists already and is private.

  python3 tools/publish.py <link or number of the game>                 only looks, sends nothing
  python3 tools/publish.py <link or number of the game> "<its name>"    replaces what is in that game

It sends nothing to a public game, to a game on the list below, or when the name is not exactly the one the game has now.
The key is added by the machine it runs on; elsewhere put it in ROBLOX_KEY. It needs the right to
publish that game (universe:publish); with only universe-places:write Roblox keeps a draft that nobody can play."""
import json, os, re, sys, time, urllib.error, urllib.request

API = os.environ.get('ROBLOX_API', 'https://apis.roblox.com')
NEVER = {'10794994253': 'Crazy Story'}  # live games of the same owner
WAIT = float(os.environ.get('ROBLOX_WAIT', 3))
FILE = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'SK8TE.rbxl')


def ask(path, body=None, kind='application/json', how=None):
    head = {'content-type': kind} if body is not None else {}
    if os.environ.get('ROBLOX_KEY'):
        head['x-api-key'] = os.environ['ROBLOX_KEY']
    try:
        with urllib.request.urlopen(urllib.request.Request(API + path, data=body, headers=head, method=how), timeout=120) as r:
            return json.loads(r.read() or b'{}')
    except urllib.error.HTTPError as e:
        sys.exit(f'Roblox said no ({e.code}): {e.read()[:300].decode(errors="replace")}\nNothing was changed.')


def number(link):
    """The number of the game (universe), from its number, its page for creators or its page for players."""
    if re.fullmatch(r'\d+', link):
        return link
    m = re.search(r'/experiences/(\d+)', link)
    if m:
        return m[1]
    m = re.search(r'/games/(\d+)', link) or re.search(r'placeId=(\d+)', link, re.I)
    if not m:
        sys.exit('There is no game in that link.')
    return str(ask(f'/universes/v1/places/{m[1]}/universe')['universeId'])


def look(game):
    if game in NEVER:
        sys.exit(f'That is {NEVER[game]}. Nothing goes there.')
    g = ask(f'/cloud/v2/universes/{game}')
    if g.get('path') != f'universes/{game}' or not g.get('rootPlace'):
        sys.exit('That game could not be read. Nothing was sent.')
    if g['displayName'] in NEVER.values():
        sys.exit(f'That is {g["displayName"]}. Nothing goes there.')
    return g


def main():
    if len(sys.argv) not in (2, 3):
        sys.exit(__doc__)
    game = number(sys.argv[1]); g = look(game)
    on = [n for n in ('desktop', 'mobile', 'tablet', 'console', 'vr') if g.get(n + 'Enabled')]
    print(f'"{g["displayName"]}", number {game}, {g.get("visibility")}, last changed {g.get("updateTime")}, can be played on: {", ".join(on) or "nothing"}')
    if g.get('visibility') != 'PRIVATE':
        sys.exit('It is not private. Nothing was sent.')
    if len(sys.argv) == 2:
        return print('Nothing was sent. To replace what is in it, give its name too.')
    if sys.argv[2] != g['displayName']:
        sys.exit('That is not its name. Nothing was sent.')
    with open(FILE, 'rb') as f:
        data = f.read()
    if not data.startswith(b'<roblox!') or len(data) < 3e6:
        sys.exit('SK8TE.rbxl is not whole. Run build.sh first. Nothing was sent.')
    place = g['rootPlace'].rsplit('/', 1)[1]
    line = '----sk8te' + os.urandom(12).hex()
    form = (f'--{line}\r\nContent-Disposition: form-data; name="request"\r\n\r\n' + json.dumps({'assetId': int(place), 'assetType': 'Place', 'published': True})
            + f'\r\n--{line}\r\nContent-Disposition: form-data; name="fileContent"; filename="SK8TE.rbxl"\r\nContent-Type: application/octet-stream\r\n\r\n').encode() + data + f'\r\n--{line}--\r\n'.encode()
    done = ask(f'/assets/v1/assets/{place}', form, f'multipart/form-data; boundary={line}', 'PATCH')
    job = done.get('operationId') or (done.get('path') or '').rsplit('/', 1)[-1]
    if not job:
        sys.exit(f'Roblox did not take it: {done}')
    for _ in range(40):
        if done.get('done'):
            break
        time.sleep(WAIT)
        done = ask(f'/assets/v1/operations/{job}')
    if not done.get('done') or done.get('error') or not done.get('response'):
        sys.exit(f'Sent, but Roblox did not say that it is up. Look at the game before you send it again: {done}')
    print(f'Published version {done["response"].get("revisionId", "?")}: https://www.roblox.com/games/{place}')
    if look(game).get('visibility') != 'PRIVATE':
        sys.exit('TAKE CARE: the game is not private any more.')


main()
