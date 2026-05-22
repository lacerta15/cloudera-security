#!/usr/bin/env python3
"""Export and analyze Ranger policies and access denials.
Usage: python3 ranger_audit.py --host ranger-host --action policies
"""
import argparse, json, urllib.request, base64, os, sys

def ranger_get(host, port, user, pw, path):
    auth = base64.b64encode(f"{user}:{pw}".encode()).decode()
    req = urllib.request.Request(f"http://{host}:{port}{path}",
          headers={"Authorization": f"Basic {auth}", "Accept": "application/json"})
    try:
        with urllib.request.urlopen(req, timeout=15) as r:
            return json.loads(r.read())
    except Exception as e:
        print(f"[ERROR] {e}"); return {}

def main():
    p = argparse.ArgumentParser()
    p.add_argument('--host',   default=os.environ.get('RANGER_HOST','localhost'))
    p.add_argument('--port',   type=int, default=6080)
    p.add_argument('--user',   default='admin')
    p.add_argument('--pass',   dest='pw', default='admin')
    p.add_argument('--action', choices=['policies','services','audit'], default='services')
    p.add_argument('--service', default='')
    args = p.parse_args()

    if args.action == 'services':
        data = ranger_get(args.host, args.port, args.user, args.pw, '/service/plugins/services')
        svcs = data if isinstance(data, list) else data.get('services', [])
        print(f"\n=== Ranger Services ({len(svcs)}) ===")
        for s in svcs:
            print(f"  [{s.get('id','?'):3}] {s.get('name','?'):25} {s.get('type','?'):15} active={s.get('isEnabled',False)}")
    elif args.action == 'policies':
        svc = args.service or ''
        url = f"/service/plugins/policies" + (f"?serviceName={svc}" if svc else "")
        data = ranger_get(args.host, args.port, args.user, args.pw, url)
        policies = data.get('policies', [])
        print(f"\n=== Ranger Policies ({len(policies)}) ===")
        for pol in policies[:30]:
            name  = pol.get('name','?')
            svc   = pol.get('service','?')
            users = ','.join(pol.get('policyItems',[{}])[0].get('users',[]) if pol.get('policyItems') else [])
            print(f"  {name:35} svc={svc:20} users={users}")

if __name__ == '__main__': main()
