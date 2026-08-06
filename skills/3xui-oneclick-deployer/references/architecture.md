# Packaged Architecture

## Fixed source baseline

The complete MHSanaei/3x-ui `v3.6.0` source tree is vendored at `upstream/3x-ui-v3.6.0`, fixed to commit `c377dca27c23549cdf84e0ffd2d287a16bee577c`. Deployment never reads upstream `master`. Upstream code changes enter this project only through an intentional update, validation, and a new release.

The installer explicitly requests the upstream `v3.6.0` release archive. Subconverter is pinned to multi-architecture image digest `sha256:9fd004f00e90a7f67631f4d9a3f435c95b0fe58e7afdce8b8c6ca28c92826632`; it never uses the mutable `latest` tag.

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
