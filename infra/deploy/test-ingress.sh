#!/usr/bin/env bash
# Test the production File Provider configuration and the built web image.
# Each simulated upstream echoes the headers it actually received.
set -euo pipefail
cd "$(dirname "$0")/../.."
web_image="${AIRIM_WEB_TEST_IMAGE:-${AIRIM_IMAGE_PREFIX:-airim/}web:${AIRIM_VERSION:-dev}}"
edge_image="${AIRIM_TRAEFIK_IMAGE:-traefik:v3.6.25}"
tmp=$(mktemp -d)
name="airim-edge-test-$$"
trap 'docker rm -f "$name-proxy" "$name-web" "$name-back" >/dev/null 2>&1 || true; docker network rm "$name" >/dev/null || true; rm -f "$tmp/cert" "$tmp/key" "$tmp/app.py"; rmdir "$tmp"' EXIT
docker network create "$name" >/dev/null
openssl req -x509 -newkey rsa:2048 -nodes -days 1 -subj /CN=localhost -out "$tmp/cert" -keyout "$tmp/key" 2>/dev/null
cat >"$tmp/app.py" <<'PY'
import http.server as h,threading
class App(h.BaseHTTPRequestHandler):
 def do_GET(self):
  if self.path=='/internal/grafana/auth':
   ok=self.headers.get('Cookie')=='test=ok' and self.headers.get('X-Forwarded-Host')=='admin.example.com' and self.headers.get('X-Forwarded-Proto')=='https' and self.headers.get('X-Forwarded-Uri')=='/grafana/d/dashboard?target=im'
   self.send_response(204 if ok else 403)
   if ok:
    self.send_header('X-Webauth-User','verified')
    self.send_header('X-Webauth-Role','Viewer')
   self.end_headers()

   return
  self.send_response(200)
  if self.server.server_port == 8333:
   self.send_header('Access-Control-Allow-Origin',self.headers.get('Origin','*'))
   self.send_header('Access-Control-Allow-Credentials','true')
   self.send_header('Access-Control-Expose-Headers','*')
  self.end_headers()
  self.wfile.write(('|'.join([str(self.server.server_port),self.path]+[self.headers.get(k,'-') for k in ['Host','X-Webauth-User','X-Webauth-Role','Authorization','Cookie','ADMIN_SESSION_ID','IM_SESSION_ID']])).encode())
 do_POST=do_PUT=do_GET
for p in [3000,8333,17748]:
 threading.Thread(target=h.ThreadingHTTPServer(('',p),App).serve_forever,daemon=True).start()
h.ThreadingHTTPServer(('',8080),App).serve_forever()
PY
docker run --name "$name-back" -d --network "$name" --network-alias gateway --network-alias grafana --network-alias mqtt --network-alias seaweedfs -v "$tmp/app.py:/app.py:ro" python:3.12-alpine python /app.py >/dev/null
docker run --name "$name-web" -d --network "$name" --network-alias web \
 -e AIRIM_IM_HOST=im.example.com -e AIRIM_ADMIN_HOST=admin.example.com -e AIRIM_MONITOR_ENABLED=true \
 -e AIRIM_OBJECTS_ORIGIN=https://objects.example.com -e AIRIM_RT_ORIGIN=wss://rt.example.com "$web_image" >/dev/null
docker run --name "$name-proxy" -d --network "$name" -p 127.0.0.1::443 \
 -v "$PWD/infra/deploy/traefik/traefik.toml:/etc/traefik/traefik.toml:ro" -v "$PWD/infra/deploy/traefik/routes.toml:/etc/traefik/dynamic/routes.toml:ro" \
 -v "$tmp/cert:/run/secrets/edge-fullchain.pem:ro" -v "$tmp/key:/run/secrets/edge-key.pem:ro" \
 -e AIRIM_IM_HOST=im.example.com -e AIRIM_ADMIN_HOST=admin.example.com -e AIRIM_OBJECTS_HOST=objects.example.com -e AIRIM_RT_HOST=rt.example.com -e AIRIM_OPS_CIDRS=127.0.0.1/32,172.16.0.0/12,192.168.0.0/16,10.0.0.0/8 "$edge_image" >/dev/null
for attempt in {1..25}; do
  if docker exec "$name-proxy" traefik healthcheck --ping >/dev/null 2>&1 && \
     docker exec "$name-web" wget -q -O /dev/null http://127.0.0.1:8080/healthz; then break; fi
  sleep 1
done
port=$(docker port "$name-proxy" 443/tcp)
python3 - "${port##*:}" <<'PY'
import http.client,re,ssl,sys
failed=0
def check(sub,path,code=200,expect=None,verb='GET',**headers):
 global failed
 conn=http.client.HTTPSConnection('127.0.0.1',int(sys.argv[1]),timeout=8,context=ssl._create_unverified_context())
 conn.request(verb,path,headers={'Host':sub+'.example.com',**headers})
 r=conn.getresponse()
 body=r.read()
 if r.status!=code or expect and expect.encode() not in body: failed+=1;print('failed',sub,path,r.status,body[:110])
 else:print('pass',sub,path,r.status)
 conn.close()
 if sub=='im' and path=='/static/imweb/':
  assert b'.wasm' not in body and 'wasm-unsafe-eval' not in r.getheader('Content-Security-Policy','')
  entry=re.search(rb'src="(/static/imweb/assets/[^"]+\.js)"',body)
  assert entry
  check('im',entry[1].decode(),verb='HEAD')
 return r
check('im','/',308)
check('im','/static/imweb/',expect='/static/imweb/assets/')
check('admin','/static/adminweb/',expect='airim-monitor')
check('im','/static/adminweb/',404)
check('admin','/static/imweb/',404)
check('admin','/api/user/Login',404)
check('admin','/grafana/session',403,verb='POST')
check('im','/static/imweb/runtime/airim.wasm',404,verb='HEAD')
check('im','/api/admin/Login',404)
check('admin','/api/admin/Login',expect='8080|/api/admin/Login',verb='POST')
check('admin','/internal/grafana/auth',404)
check('im','/api/message/Send',expect='8080|/api/message/Send',verb='POST')
check('admin','/grafana/d/dashboard?target=im',403)
check('admin','/grafana/d/dashboard?target=im',expect='3000|/grafana/d/dashboard?target=im|admin.example.com|verified|Viewer|-|-|-|-',Cookie='test=ok',Authorization='bad',ADMIN_SESSION_ID='bad',**{'X-Webauth-User':'spoofed','X-Webauth-Role':'Admin'})
check('rt','/mqtt',expect='17748|/mqtt')
check('rt','/mqtt/x',404)
check('objects','/private/key?q=%2B%2F&partNumber=1',expect='8333|/private/key?q=%2B%2F&partNumber=1|objects.example.com|-|-|-|-|-|-',verb='PUT',Cookie='test',Authorization='bad',ADMIN_SESSION_ID='test')
check('objects','/private/key',404,verb='DELETE')
r=check('objects','/private/key',Origin='https://other.example.com')
assert not r.getheader('Access-Control-Allow-Origin') and not r.getheader('Access-Control-Allow-Credentials')
r=check('objects','/private/key',Origin='https://admin.example.com')
assert r.getheader('Access-Control-Allow-Origin')=='https://admin.example.com' and not r.getheader('Access-Control-Allow-Credentials')
assert 'ETag' in r.getheader('Access-Control-Expose-Headers') and '*' not in r.getheader('Access-Control-Expose-Headers')
r=check('objects','/private/key',verb='OPTIONS',Origin='https://im.example.com',**{'Access-Control-Request-Method':'PUT'})
if r.getheader('Access-Control-Allow-Origin')!='https://im.example.com' or failed:
 raise SystemExit('ingress contract failed')
PY

# With no DNS, keep the same IP on all three TLS listeners. Browsers
# omit SNI for IP literals, so also verify the default certificate.
docker rm -f "$name-proxy" "$name-web" >/dev/null
docker run --name "$name-web" -d --network "$name" --network-alias web \
 -e AIRIM_IM_HOST=im.internal -e AIRIM_ADMIN_HOST=admin.internal -e AIRIM_MONITOR_ENABLED=true \
 -e AIRIM_OBJECTS_ORIGIN=https://127.0.0.1:9443 -e AIRIM_RT_ORIGIN=wss://127.0.0.1 "$web_image" >/dev/null
docker run --name "$name-proxy" -d --network "$name" -p 127.0.0.1::443 -p 127.0.0.1::8443 -p 127.0.0.1::9443 \
 -v "$PWD/infra/deploy/traefik/lan.toml:/etc/traefik/traefik.toml:ro" -v "$PWD/infra/deploy/traefik/routes.toml:/etc/traefik/dynamic/routes.toml:ro" \
 -v "$tmp/cert:/run/secrets/edge-fullchain.pem:ro" -v "$tmp/key:/run/secrets/edge-key.pem:ro" \
 -e AIRIM_LAN_IP=127.0.0.1 -e AIRIM_OPS_CIDRS=127.0.0.1/32,172.16.0.0/12,192.168.0.0/16,10.0.0.0/8 "$edge_image" >/dev/null
for attempt in {1..25}; do
  if docker exec "$name-proxy" traefik healthcheck --ping >/dev/null 2>&1 && \
     docker exec "$name-web" wget -q -O /dev/null http://127.0.0.1:8080/healthz; then break; fi
  sleep 1
done
ports=()
for listener in 443 8443 9443; do
  target=$(docker port "$name-proxy" "$listener/tcp")
  ports+=("${target##*:}")
done
python3 - "$tmp/cert" "${ports[@]}" <<'PY'
import http.client,ssl,sys
cert=ssl.PEM_cert_to_DER_cert(open(sys.argv[1]).read())
ports=dict(zip([443,8443,9443],map(int,sys.argv[2:])))
def check(port,path,code,expect=None,method='GET',**headers):
 host='127.0.0.1'+('' if port==443 else ':'+str(port))
 c=http.client.HTTPSConnection('127.0.0.1',ports[port],timeout=10,context=ssl._create_unverified_context())
 c.connect()
 assert c.sock.getpeercert(binary_form=True)==cert, 'wrong LAN certificate'
 c.request(method,path,headers={'Host':host,**headers})
 r=c.getresponse()
 body=r.read()
 c.close()
 print('LAN',port,path,r.status)
 assert r.status==code and (not expect or expect.encode() in body)
 return r
assert check(443,'/',308).getheader('Location')=='/static/imweb/'
assert check(8443,'/',308).getheader('Location')=='/static/adminweb/'
check(443,'/static/imweb/',200,'https://127.0.0.1:9443')
check(8443,'/static/adminweb/',200,'airim-monitor')
check(443,'/static/adminweb/',404)
check(8443,'/static/imweb/',404)
check(443,'/api/admin/Login',404)
check(8443,'/api/user/Login',404)
check(443,'/grafana/api/user',404)
check(8443,'/api/admin/Login',200,'8080|/api/admin/Login|127.0.0.1:8443',method='POST')
check(443,'/mqtt',200,'17748|/mqtt')
check(9443,'/bucket/key?partNumber=1',200,'8333|/bucket/key?partNumber=1|127.0.0.1:9443')
for origin in ['https://127.0.0.1','https://127.0.0.1:8443']:
 r=check(9443,'/bucket/key',200,Origin=origin)
 assert r.getheader('Access-Control-Allow-Origin')==origin
PY
