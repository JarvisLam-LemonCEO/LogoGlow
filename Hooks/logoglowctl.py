#!/usr/bin/env python3
"""Local, opt-in control for scripts and Shortcuts; no private data or network."""
import argparse, json, pathlib, tempfile, os, time, uuid, math
ROOT = pathlib.Path.home() / 'Library/Application Support/LogoGlow/Control'
MODES = ['Steady','Off','Breathe','Battery','Mic','Music','Morse Code','Automatic','Charging','Performance','Heartbeat','Pattern','Focus','Progress','Meeting','Notifications','Smart']
def write(name, data):
    ROOT.mkdir(parents=True, exist_ok=True, mode=0o700)
    if ROOT.is_symlink(): raise ValueError('Control directory must not be a symlink')
    fd, tmp = tempfile.mkstemp(dir=ROOT)
    try:
        with os.fdopen(fd,'w') as f: json.dump(data,f,allow_nan=False)
        os.replace(tmp, ROOT/name)
    finally:
        if os.path.exists(tmp): os.unlink(tmp)
def main():
    p=argparse.ArgumentParser(description=__doc__)
    sub=p.add_subparsers(dest='action',required=True)
    sub.add_parser('toggle')
    m=sub.add_parser('mode'); m.add_argument('mode',choices=MODES)
    for name,low,high in [('brightness',5,100),('focus',1,120)]:
        m=sub.add_parser(name); m.add_argument('value',type=float)
    m=sub.add_parser('signal'); m.add_argument('kind',choices=['progress','meeting','notification']); m.add_argument('value',type=float); m.add_argument('--ttl',type=float,default=30)
    a=p.parse_args(); t=time.time()
    if a.action=='signal':
        if not 0<=a.value<=1 or not 1<=a.ttl<=3600: p.error('value 0..1, TTL 1..3600 seconds')
        write(a.kind+'.json',dict(kind=a.kind,value=a.value,ttl=a.ttl,updated=t))
    else:
        v=getattr(a,'value',None)
        if a.action=='brightness' and not 5<=v<=100: p.error('brightness 5..100')
        if a.action=='focus' and not 1<=v<=120: p.error('focus 1..120 minutes')
        write('command.json',dict(id=str(uuid.uuid4()),action=a.action,mode=getattr(a,'mode',None),value=v,updated=t))
    print('Queued locally; LogoGlow must be running with script control enabled.')
if __name__=='__main__': main()
