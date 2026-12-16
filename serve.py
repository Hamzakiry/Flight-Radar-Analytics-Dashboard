"""Local web preview and a small, cached OpenSky proxy (no API secret)."""
import argparse
import json
import threading
import time
import urllib.error
import urllib.request
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

SOURCE = 'https://opensky-network.org/api/states/all'
BUILD = Path(__file__).parent / 'flutter_app/build/web'
lock = threading.Lock()
cache = {'data': None, 'at': 0.0, 'retry_at': 0.0}


def current_states():
    with lock:
        now = time.monotonic()
        if cache['data'] is not None and now - cache['at'] < 60:
            return cache['data']
        if now < cache['retry_at']:
            raise RuntimeError('Quota OpenSky atteint. Réessayez plus tard.')
        request = urllib.request.Request(SOURCE, headers={'User-Agent': 'NadorFlightMonitor/1.0'})
        try:
            with urllib.request.urlopen(request, timeout=15) as response:
                data = response.read()
            parsed = json.loads(data)
            if not isinstance(parsed, dict) or not isinstance(parsed.get('time'), (int, float)):
                raise ValueError('Réponse OpenSky invalide')
            cache.update(data=data, at=time.monotonic())
            return data
        except urllib.error.HTTPError as error:
            if error.code == 429:
                retry = error.headers.get('X-Rate-Limit-Retry-After-Seconds', '300')
                try:
                    cache['retry_at'] = now + max(60, min(float(retry), 86400))
                except ValueError:
                    cache['retry_at'] = now + 300
                raise RuntimeError('Quota OpenSky atteint. Réessayez plus tard.') from error
            raise RuntimeError('OpenSky est temporairement indisponible.') from error


class Handler(SimpleHTTPRequestHandler):
    def __init__(self, *args, **kwargs):
        super().__init__(*args, directory=str(BUILD), **kwargs)

    def do_GET(self):
        if self.path.split('?')[0] != '/api/states':
            return super().do_GET()
        try:
            data = current_states()
            self.send_response(200)
        except Exception as error:
            data = json.dumps({'error': str(error)}, ensure_ascii=False).encode('utf-8')
            self.send_response(503)
        self.send_header('Content-Type', 'application/json; charset=utf-8')
        self.send_header('Cache-Control', 'no-store')
        self.send_header('Content-Length', str(len(data)))
        self.end_headers()
        self.wfile.write(data)


if __name__ == '__main__':
    parser = argparse.ArgumentParser()
    parser.add_argument('--port', type=int, default=8766)
    args = parser.parse_args()
    if not (BUILD / 'index.html').exists():
        raise SystemExit('Compilez d’abord : cd flutter_app && flutter build web --web-renderer html --release')
    print(f'Ouvrir http://127.0.0.1:{args.port}/', flush=True)
    ThreadingHTTPServer(('127.0.0.1', args.port), Handler).serve_forever()
