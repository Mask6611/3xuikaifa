#!/usr/bin/env python3
import hashlib,json
from http.server import BaseHTTPRequestHandler,ThreadingHTTPServer
from pathlib import Path
FLAG=Path('/etc/x-ui/custom/subcenter-new-enabled');HASH=Path('/etc/x-ui/custom/subcenter-password.sha256')
def valid(p):return hashlib.sha256(str(p).encode()).hexdigest()==HASH.read_text().strip()
class H(BaseHTTPRequestHandler):
 def out(self,c,d):
  b=json.dumps(d,ensure_ascii=False).encode();self.send_response(c);self.send_header('Content-Type','application/json');self.send_header('Content-Length',str(len(b)));self.end_headers();self.wfile.write(b)
 def do_GET(self):
  if self.path!='/status':return self.out(404,{'error':'not found'})
  self.out(200,{'newSubscriptionsEnabled':not FLAG.exists() or FLAG.read_text().strip()!='0'})
 def do_POST(self):
  if self.path not in ('/unlock','/toggle','/password'):return self.out(404,{'error':'not found'})
  try:d=json.loads(self.rfile.read(min(int(self.headers.get('Content-Length','0')),4096)) or b'{}')
  except:return self.out(400,{'error':'bad request'})
  if not valid(d.get('password','')):return self.out(403,{'error':'密码错误'})
  if self.path=='/unlock':return self.out(200,{'unlocked':True})
  if self.path=='/password':
   n=str(d.get('newPassword',''))
   if len(n)<6:return self.out(400,{'error':'新密码至少 6 位'})
   HASH.write_text(hashlib.sha256(n.encode()).hexdigest());return self.out(200,{'changed':True})
  e=bool(d.get('enabled'));FLAG.write_text('1' if e else '0');self.out(200,{'newSubscriptionsEnabled':e})
 def log_message(self,*_):pass
ThreadingHTTPServer(('127.0.0.1',25501),H).serve_forever()
