import json, os, pathlib, subprocess, tempfile, unittest
ROOT=pathlib.Path(__file__).resolve().parents[1]
class Helpers(unittest.TestCase):
    def setUp(self):
        self.tmp=tempfile.TemporaryDirectory(); self.home=pathlib.Path(self.tmp.name); self.env=dict(os.environ,HOME=str(self.home),CLAUDE_CONFIG_DIR=str(self.home/'.claude'),CODEX_HOME=str(self.home/'.codex'))
    def tearDown(self): self.tmp.cleanup()
    def run_script(self,name,*args,stdin=None,ok=True):
        result=subprocess.run(['python3',str(ROOT/'Hooks'/name),*args],env=self.env,input=stdin,text=True,capture_output=True)
        self.assertEqual(result.returncode==0,ok,result.stderr); return result
    def test_cli(self):
        self.run_script('logoglowctl.py','mode','Steady'); path=self.home/'Library/Application Support/LogoGlow/Control/command.json'
        data=json.loads(path.read_text()); self.assertEqual(data['mode'],'Steady'); self.assertEqual(path.stat().st_mode&0o777,0o600)
        self.run_script('logoglowctl.py','brightness','101',ok=False); self.assertEqual(json.loads(path.read_text()),data)
        self.run_script('logoglowctl.py','signal','progress','0.42','--ttl','90'); self.assertEqual(json.loads(path.with_name('progress.json').read_text())['value'],0.42)
        self.run_script('logoglowctl.py','signal','meeting','nan',ok=False)
    def test_agents(self):
        for agent,relative in [('claude','.claude/settings.json'),('codex','.codex/hooks.json')]:
            path=self.home/relative; path.parent.mkdir(exist_ok=True); original={'hooks':{'Stop':[{'hooks':[{'type':'command','command':'echo unrelated'}]}]},'other':'keep'}; path.write_text(json.dumps(original))
            self.run_script('agents.py','connect',agent); data=json.loads(path.read_text()); self.assertEqual(data['other'],'keep'); self.assertIn(original['hooks']['Stop'][0],data['hooks']['Stop'])
            self.run_script('agents.py','connect',agent); self.assertEqual(json.loads(path.read_text()),data)
            self.run_script('agents.py','event',agent,'UserPromptSubmit',stdin=json.dumps({'session_id':'test','prompt':'secret'})); folder=self.home/'Library/Application Support/LogoGlow/Agents'; files=list(folder.glob(agent+'-*.json')); self.assertEqual(len(files),1); self.assertNotIn('secret',files[0].read_text())
            self.run_script('agents.py','disconnect',agent); self.assertEqual(json.loads(path.read_text()),original); self.assertFalse(files[0].exists()); self.assertTrue(list(path.parent.glob(path.name+'.logoglow-backup-*')))
if __name__=='__main__': unittest.main()
