#!/usr/bin/env python3
import json,sqlite3,threading,time
from datetime import datetime
from http.server import BaseHTTPRequestHandler,ThreadingHTTPServer
XUI='/etc/x-ui/x-ui.db';DB='/etc/x-ui/custom/monthly-traffic.db'
def month():return datetime.now().strftime('%Y-%m')
def setup():
 c=sqlite3.connect(DB);c.executescript('CREATE TABLE IF NOT EXISTS baseline(email TEXT PRIMARY KEY,up INTEGER,down INTEGER);CREATE TABLE IF NOT EXISTS monthly(month TEXT,email TEXT,up INTEGER DEFAULT 0,down INTEGER DEFAULT 0,PRIMARY KEY(month,email));');c.commit();c.close()
def sample():
 try:
  s=sqlite3.connect(XUI);rows=s.execute('SELECT email,up,down FROM client_traffics').fetchall();s.close();c=sqlite3.connect(DB);m=month()
  for email,up,down in rows:
   old=c.execute('SELECT up,down FROM baseline WHERE email=?',(email,)).fetchone()
   if old is None:c.execute('INSERT OR REPLACE INTO baseline VALUES(?,?,?)',(email,up,down));continue
   du=up-old[0] if up>=old[0] else up;dd=down-old[1] if down>=old[1] else down
   c.execute('INSERT INTO monthly VALUES(?,?,?,?) ON CONFLICT(month,email) DO UPDATE SET up=up+excluded.up,down=down+excluded.down',(m,email,max(0,du),max(0,dd)));c.execute('UPDATE baseline SET up=?,down=? WHERE email=?',(up,down,email))
  c.commit();c.close()
 except Exception:pass
def loop():
 while True:sample();time.sleep(60)
class H(BaseHTTPRequestHandler):
 def do_GET(self):
  if self.path!='/status':self.send_response(404);self.end_headers();return
  sample();c=sqlite3.connect(DB);m=month();r=c.execute('SELECT COALESCE(SUM(up),0),COALESCE(SUM(down),0),COUNT(DISTINCT email) FROM monthly WHERE month=?',(m,)).fetchone();c.close();b=json.dumps({'month':m,'up':r[0],'down':r[1],'total':r[0]+r[1],'clients':r[2]}).encode();self.send_response(200);self.send_header('Content-Type','application/json');self.send_header('Content-Length',str(len(b)));self.end_headers();self.wfile.write(b)
 def log_message(self,*_):pass
setup();sample();threading.Thread(target=loop,daemon=True).start();ThreadingHTTPServer(('127.0.0.1',25502),H).serve_forever()
