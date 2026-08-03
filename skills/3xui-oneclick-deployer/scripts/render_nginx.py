#!/usr/bin/env python3
import argparse
from pathlib import Path
p=argparse.ArgumentParser()
for x in ('output','sub-id','subcenter-path','panel-path'):p.add_argument('--'+x,required=True)
for x in ('public-port','panel-port','sub-port'):p.add_argument('--'+x,type=int,required=True)
a=p.parse_args();s=a.subcenter_path
conf=f'''server {{
 listen {a.public_port}; server_name _;
 location = /s/{s}/ {{ root /www/wwwroot/subcenter; try_files /index.html =404; default_type text/html; add_header Cache-Control no-store; }}
 location = /s/{s}/app.js {{ alias /www/wwwroot/subcenter/app.js; default_type application/javascript; add_header Cache-Control no-store; }}
 location = /packaged-subcenter-menu.js {{ alias /www/wwwroot/subcenter/menu.js; default_type application/javascript; add_header Cache-Control no-store; }}
 location = /s/{s}/stash {{ proxy_pass "http://127.0.0.1:25500/sub?target=clash&url=http%3A%2F%2F127.0.0.1%3A{a.sub_port}%2Fsub%2F{a.sub_id}&insert=false"; }}
 location = /s/{s}/clash {{ proxy_pass "http://127.0.0.1:25500/sub?target=clash&url=http%3A%2F%2F127.0.0.1%3A{a.sub_port}%2Fsub%2F{a.sub_id}&insert=false"; }}
 location = /s/{s}/quanx {{ proxy_pass "http://127.0.0.1:25500/sub?target=quanx&url=http%3A%2F%2F127.0.0.1%3A{a.sub_port}%2Fsub%2F{a.sub_id}&list=true"; }}
 location = /s/{s}/shadowrocket {{ proxy_pass http://127.0.0.1:{a.sub_port}/sub/{a.sub_id}; }}
 location = /s/{s}/quanx-nodes {{ proxy_pass "http://127.0.0.1:25500/sub?target=quanx&url=http%3A%2F%2F127.0.0.1%3A{a.sub_port}%2Fsub%2F{a.sub_id}&list=true"; }}
 location = /s/{s}/shadowrocket-nodes {{ proxy_pass http://127.0.0.1:{a.sub_port}/sub/{a.sub_id}; }}
 location ^~ /s/{s}/gate/ {{ proxy_pass http://127.0.0.1:25501/; }}
 location = /s/{s}/traffic/status {{ proxy_pass http://127.0.0.1:25502/status; }}
 location / {{ proxy_pass http://127.0.0.1:{a.panel_port}; proxy_http_version 1.1; proxy_set_header Host $host; proxy_set_header X-Real-IP $remote_addr; proxy_set_header Upgrade $http_upgrade; proxy_set_header Connection "upgrade"; proxy_set_header Accept-Encoding ""; sub_filter_types text/html; sub_filter_once on; sub_filter '</body>' '<script src="/packaged-subcenter-menu.js"></script></body>'; }}
}}
'''
Path(a.output).write_text(conf)
