import http.server,ssl,threading,functools
H=functools.partial(http.server.SimpleHTTPRequestHandler,directory='www')
a=http.server.ThreadingHTTPServer(('',8125),H); b=http.server.ThreadingHTTPServer(('',8443),H)
c=ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER); c.load_cert_chain('cert.pem','key.pem'); b.socket=c.wrap_socket(b.socket,server_side=True)
threading.Thread(target=a.serve_forever,daemon=True).start(); b.serve_forever()
