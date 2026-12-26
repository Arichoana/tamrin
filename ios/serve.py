import http.server,ssl,threading,functools,subprocess,os,re,time,urllib.parse
class H(http.server.SimpleHTTPRequestHandler):
    until=0
    def __init__(s,*a,**k): super().__init__(*a,directory='www',**k)
    def ok(s,t='ok'):
        s.send_response(200); s.send_header('Content-Length',str(len(t))); s.end_headers(); s.wfile.write(t.encode())
    def do_GET(s):
        u=urllib.parse.urlparse(s.path); q=dict(urllib.parse.parse_qsl(u.query))
        if u.path=='/play' and re.fullmatch(r'[a-z0-9]+',q.get('f','')): threading.Timer(float(q.get('d','0')),lambda:subprocess.Popen(['afplay','ios/aud/'+q['f']+'.m4a'])).start(); return s.ok()
        if u.path=='/down': H.until=time.time()+float(q.get('s','30')); return s.ok()
        if time.time()<H.until: s.close_connection=True; return s.connection.shutdown(2)
        return super().do_GET()
    def do_POST(s):
        u=urllib.parse.urlparse(s.path); q=dict(urllib.parse.parse_qsl(u.query)); b=s.rfile.read(int(s.headers.get('Content-Length') or 0))
        if u.path=='/save': open('out/'+os.path.basename(q.get('n','x')),'wb').write(b)
        elif u.path=='/log': open('out/log.txt','ab').write(time.strftime('%H:%M:%S ').encode()+b+b'\n')
        s.ok()
a=http.server.ThreadingHTTPServer(('',8125),H); b=http.server.ThreadingHTTPServer(('',8443),H)
c=ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER); c.load_cert_chain('cert.pem','key.pem'); b.socket=c.wrap_socket(b.socket,server_side=True)
threading.Thread(target=a.serve_forever,daemon=True).start(); b.serve_forever()
