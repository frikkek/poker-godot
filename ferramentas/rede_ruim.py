"""Internet ruim de mentira, para testar o online num PC só: fica no meio entre os clientes e o host (UDP).
Uso: python ferramentas/rede_ruim.py <porta de entrada> <porta do host> <atraso ms> <tremida ms> <perda %> [segundos]
O host abre na porta dele; os clientes entram em 127.0.0.1:<porta de entrada>. Não mexe na rede do Windows.
"""
import heapq, random, select, socket, sys, time
ent, host, atraso, treme, perda = (float(x) for x in sys.argv[1:6])
fim = time.time() + (float(sys.argv[6]) if len(sys.argv) > 6 else 120)
casa = ("127.0.0.1", int(host))
def soquete(porta):
    s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM); s.setblocking(False)
    try: s.ioctl(0x9800000C, False)      # Windows: porta fechada do outro lado não derruba a leitura
    except (OSError, AttributeError, ValueError): pass
    s.bind(("127.0.0.1", porta)); return s
boca = soquete(int(ent)); de, para = {}, {}; fila = []; n = total = fora = 0
while time.time() < fim:
    espera = max(0.0, min(0.01, fila[0][0] - time.time())) if fila else 0.01
    for s in select.select([boca] + list(de), [], [], espera)[0]:
        while True:
            try: dados, quem = s.recvfrom(65535)
            except OSError: break
            total += 1
            if random.random() * 100 < perda: fora += 1; continue
            if s is boca:
                if quem not in para: q = soquete(0); para[quem] = q; de[q] = quem
                saida, dest = para[quem], casa
            else: saida, dest = boca, de[s]
            n += 1; heapq.heappush(fila, (time.time() + (atraso + abs(random.gauss(0, treme))) / 1000, n, saida, dest, dados))
    while fila and fila[0][0] <= time.time():
        _, _, s, dest, dados = heapq.heappop(fila)
        try: s.sendto(dados, dest)
        except OSError: pass
print(f"pacotes {total}, perdidos {fora}")
