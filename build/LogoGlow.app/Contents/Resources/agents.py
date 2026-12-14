#!/usr/bin/env python3
"""Opt-in agent hooks. No network, prompt persistence, or permission decisions."""
import hashlib, json, os, pathlib, shlex, shutil, sys, tempfile, time

ROOT = pathlib.Path.home() / 'Library/Application Support/LogoGlow/Agents'
EVENTS = {'SessionStart':'waiting','UserPromptSubmit':'working','PreToolUse':'working',
          'PostToolUse':'working','PermissionRequest':'attention','Stop':'attention',
          'Interrupt':'waiting','SessionEnd':'ended'}
CLAUDE = dict(EVENTS, Notification='attention', PostToolUseFailure='working', StopFailure='attention')
CODEX = dict(EVENTS, PreModelRequest='working')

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

def configure(action,agent):
    path = config(agent)
    if path.is_symlink(): raise ValueError('Refusing to replace symlink: '+str(path))
    if action=='disconnect' and not path.exists(): return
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
    if action=='connect':
        ROOT.mkdir(parents=True,exist_ok=True,mode=0o700)
        dest=ROOT/'agents.py'
        if pathlib.Path(__file__).resolve()!=dest.resolve(): shutil.copyfile(__file__,dest); dest.chmod(0o600)
        for event in (CLAUDE if agent=='claude' else CODEX):
            group={'hooks':[{'type':'command','command':prefix+event,'timeout':1}]}
            if agent=='claude' and event=='Notification': group['matcher']='permission_prompt|idle_prompt|elicitation_dialog'
            hooks.setdefault(event,[]).append(group)
    if path.exists():
        backup=path.with_name(path.name+'.logoglow-backup-'+str(time.time_ns()))
        shutil.copy2(path,backup); backup.chmod(0o600)
    atomic(path,data)
    if action=='disconnect':
        for p in ROOT.glob(agent+'-*.json'): p.unlink(missing_ok=True)
    print(action+' '+agent+': '+str(path))

def event(agent,name):
    # Read stdin in memory only; discard all content except session ID and event metadata.
    d=json.load(sys.stdin)
    session=d.get('session_id')
    if not isinstance(session,str) or not session: return
    status=(CLAUDE if agent=='claude' else CODEX).get(name)
    if name=='Notification' and d.get('notification_type') not in ('permission_prompt','idle_prompt','elicitation_dialog'): return
    if not status: return
    path=ROOT/(agent+'-'+hashlib.sha256(session.encode()).hexdigest()[:32]+'.json')
    if status=='ended': path.unlink(missing_ok=True); return
    atomic(path,{'agent':agent,'state':status,'updated':time.time()})

if __name__=='__main__':
    try:
        action,agent=sys.argv[1:3]
        if agent not in ('claude','codex'): raise ValueError('Unknown agent')
        if action=='event': event(agent,sys.argv[3])
        elif action in ('connect','disconnect'): configure(action,agent)
        else: raise ValueError('Use connect/disconnect claude/codex')
    except Exception as exc:
        if len(sys.argv)>1 and sys.argv[1]=='event': sys.exit(0) # never interfere with the agent
        print(str(exc),file=sys.stderr); sys.exit(1)
