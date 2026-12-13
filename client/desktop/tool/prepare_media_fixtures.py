"""Generate synthetic fixtures and compressed native-test defines (requires ffmpeg).
Usage: python3 tool/prepare_media_fixtures.py /absolute/output/directory
Existing files are not overwritten.
"""
import base64
import gzip
import json
from pathlib import Path
import subprocess
import sys

root = Path(sys.argv[1]).resolve()
root.mkdir(parents=True, exist_ok=True)

def ffmpeg(*args):
    subprocess.run(['ffmpeg', '-n', '-loglevel', 'error', *args], check=True)

ffmpeg('-f', 'lavfi', '-i', 'testsrc=size=64x64:rate=10', '-t', '3', '-pix_fmt', 'yuv420p', str(root / 'sample.mp4'))
ffmpeg('-f', 'lavfi', '-i', 'sine=frequency=440:duration=3', str(root / 'sample.wav'))
ffmpeg('-f', 'lavfi', '-i', 'color=red:size=32x32', '-frames:v', '1', str(root / 'sample.png'))
for extension in ['jpg', 'webp']:
    ffmpeg('-i', str(root / 'sample.png'), str(root / f'sample.{extension}'))
ffmpeg('-i', str(root / 'sample.mp4'), '-t', '1', str(root / 'sample.gif'))
with (root / 'sample.txt').open('x') as output:
    output.write('跨分片文件消息测试\n' * 40000)
fixtures = {p.name: base64.b64encode(p.read_bytes()).decode() for p in root.glob('sample.*') if p.suffix != '.txt'}
encoded = base64.b64encode(gzip.compress(json.dumps(fixtures).encode())).decode()
# Sibling path keeps configuration out of the upload fixture directory.
with root.with_suffix('.defines.json').open('x') as output:
    json.dump({'MEDIA_FIXTURES_DATA': encoded}, output)
print(f'Fixtures: {root}\nNative test defines: {root.with_suffix(".defines.json")}')
