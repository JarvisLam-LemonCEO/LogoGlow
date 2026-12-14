#!/usr/bin/env python3
"""Optional migration: remove only old LogoGlow agent hooks; preserve unrelated hooks and create backups."""
import json, os, pathlib, shlex, shutil, sys, tempfile, time

ROOT = pathlib.Path.home() / 'Library/Application Support/LogoGlow/Agents'
def atomic(path, value):
    path.parent.mkdir(parents=True, exist_ok=True, mode=0o700)
    fd, temp = tempfile.mkstemp(dir=path.parent)
    try:
        with os.fdopen(fd, 'w') as f: json.dump(value,f,indent=2); f.write('\n')
        if path.exists(): os.chmod(temp, path.stat().st_mode & 0o777)
        os.replace(temp,path)
    finally:
        if os.path.exists(temp): os.unlink(temp)

def config(agent):
    if agent == 'claude': return pathlib.Path(os.environ.get('CLAUDE_CONFIG_DIR',pathlib.Path.home()/'.claude'))/'settings.json'
    return pathlib.Path(os.environ.get('CODEX_HOME',pathlib.Path.home()/'.codex'))/'hooks.json'

def command_prefix(agent):
    return ' '.join(map(shlex.quote,['/usr/bin/python3',str(ROOT/'agents.py'),'event',agent]))+' '

def disconnect(agent):
    path = config(agent)
    if path.is_symlink(): raise ValueError('Refusing to replace symlink: '+str(path))
    if not path.exists(): return
    data = json.loads(path.read_text()) if path.exists() else {}
    if not isinstance(data,dict): raise ValueError('Expected JSON object')
    hooks = data.setdefault('hooks',{})
    if not isinstance(hooks,dict): raise ValueError('Expected hooks object')
    prefix = command_prefix(agent)
    for event,groups in list(hooks.items()):
        if not isinstance(groups,list): raise ValueError('Unexpected hook groups')
        new=[]
        for group in groups:
            if not isinstance(group,dict) or not isinstance(group.get('hooks'),list): raise ValueError('Unexpected hook group')
            remaining=[h for h in group['hooks'] if not (isinstance(h,dict) and isinstance(h.get('command'),str) and h['command'].startswith(prefix))]
            if len(remaining)==len(group['hooks']): new.append(group)
            elif remaining: new.append(dict(group,hooks=remaining))
        if new: hooks[event]=new
        else: hooks.pop(event,None)
    if path.exists():
        backup=path.with_name(path.name+'.logoglow-backup-'+str(time.time_ns()))
        shutil.copy2(path,backup); backup.chmod(0o600)
    atomic(path,data)
    for p in ROOT.glob(agent+'-*.json'): p.unlink(missing_ok=True)
    print('Disconnected '+agent+': '+str(path))

if __name__=='__main__':
    try:
        if len(sys.argv)!=2 or sys.argv[1] not in ('claude','codex'): raise ValueError('Usage: remove-legacy-agent-hooks.py claude|codex')
        disconnect(sys.argv[1])
    except Exception as exc:
        print(str(exc),file=sys.stderr); sys.exit(1)
