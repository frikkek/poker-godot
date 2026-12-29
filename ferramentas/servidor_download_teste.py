import http.server,time,socketserver
K={}
class H(http.server.BaseHTTPRequestHandler):
    def log_message(s,*a): pass
    def do_GET(s):
        if s.path=="/404": s.send_error(404); return
        if s.path in("/cai","/pedacos"):   # aceita pedaços; "/cai" derruba a conexão no meio de cada pedaço, até a 3ª vez
            T=120000000; a,b=s.headers["Range"].split("=")[1].split("-"); a=int(a); b=min(int(b),T-1)
            if a>=T: s.send_error(416); return
            s.send_response(206); s.send_header("Content-Range",f"bytes {a}-{b}/{T}"); s.send_header("Content-Length",str(b-a+1)); s.end_headers()
            K[s.path]=K.get(s.path,0)+1; k=a//1000000
            corta = s.path=="/cai" and K[s.path] in (2,3)
            try: s.wfile.write((bytes([k%251])*(b-a+1))[: 5000000 if corta else None])
            except OSError: pass
            if corta: s.close_connection=True
            return
        if s.path=="/grande":   # do tamanho do jogo de verdade
            b=b"y"*4000000; s.send_response(200); s.send_header("Content-Length",str(270*len(b))); s.end_headers()
            try:
                for i in range(270): s.wfile.write(b)
            except OSError: pass
            return
        n=40; bloco=b"x"*500000
        s.send_response(200); s.send_header("Content-Length",str(n*len(bloco))); s.end_headers()
        try:
            for i in range(n):
                if s.path=="/parado" and i==30: time.sleep(25); return
                s.wfile.write(bloco); s.wfile.flush()
                time.sleep(1.0 if s.path=="/lento" else 0.03)
        except OSError: pass
class S(socketserver.ThreadingMixIn,http.server.HTTPServer): daemon_threads=True
S(("127.0.0.1",8765),H).serve_forever()
