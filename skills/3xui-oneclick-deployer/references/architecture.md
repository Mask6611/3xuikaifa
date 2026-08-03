# Packaged Architecture

- Public Nginx port: `2053` by default.
- Internal 3x-ui panel: `127.0.0.1:2054`.
- Native 3x-ui subscription service: `2096`.
- VLESS Reality inbound: `8443` TCP.
- Shadowsocks inbound: `8388` TCP/UDP.
- Subconverter: `127.0.0.1:25500` in Docker.
- Admission-control API: `127.0.0.1:25501`.
- Monthly-traffic API: `127.0.0.1:25502`.
- Subscription center: random `/s/<path>/` under the public panel port.

The installer stores generated values in `/etc/x-ui/custom/deployment.env`, human-readable handoff information in `/root/3xui-deployment.txt`, subscription-center files in `/www/wwwroot/subcenter`, and Nginx configuration in `/etc/nginx/conf.d/3xui-packaged.conf` or the detected BaoTa Nginx vhost directory.

Monthly totals begin at service installation time because upstream 3x-ui stores cumulative traffic, not trustworthy historical month boundaries.
