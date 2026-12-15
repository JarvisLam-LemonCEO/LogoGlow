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
    def test_legacy_cleanup(self):
        import shlex
        for agent,relative in [('claude','.claude/settings.json'),('codex','.codex/hooks.json')]:
            path=self.home/relative; path.parent.mkdir(exist_ok=True)
            root=self.home/'Library/Application Support/LogoGlow/Agents'; root.mkdir(parents=True,exist_ok=True)
            command=' '.join(map(shlex.quote,['/usr/bin/python3',str(root/'agents.py'),'event',agent]))+' Stop'
            unrelated={'type':'command','command':'echo unrelated'}
            old={'hooks':{'Stop':[{'hooks':[unrelated,{'type':'command','command':command}]}]},'other':'keep'}
            path.write_text(json.dumps(old)); event=root/(agent+'-old.json'); event.write_text('{}')
            r=subprocess.run(['python3',str(ROOT/'Migration/remove-legacy-agent-hooks.py'),agent],env=self.env,capture_output=True,text=True)
            self.assertEqual(r.returncode,0,r.stderr)
            self.assertEqual(json.loads(path.read_text()),{'hooks':{'Stop':[{'hooks':[unrelated]}]},'other':'keep'})
            self.assertFalse(event.exists()); self.assertTrue(list(path.parent.glob(path.name+'.logoglow-backup-*')))
    def test_morse_cli(self):
        self.run_script('logoglowctl.py','mode','Morse Code')
        for mode in ['Agents','Smart','Automatic','Native recovery']:
            self.run_script('logoglowctl.py','mode',mode,ok=False)

class Localization(unittest.TestCase):
    def test_language_keys(self):
        import re
        catalogs=[]
        for language in ('zh-Hant','zh-Hans'):
            path=ROOT/'Resources'/f'{language}.lproj'/'Localizable.strings'
            entries=re.findall(r'^("(?:\\.|[^"\\])*")\s*=\s*("(?:\\.|[^"\\])*");$',path.read_text(),re.M)
            catalog={json.loads(key):json.loads(value) for key,value in entries}
            self.assertEqual(len(entries),len(catalog))
            self.assertTrue(all(catalog.values()))
            self.assertGreaterEqual(len(catalog),350)
            catalogs.append(catalog)
            self.assertTrue((path.parent/'InfoPlist.strings').is_file())
        self.assertEqual(set(catalogs[0]),set(catalogs[1]))
        source=(ROOT/'Sources'/'LogoGlow.swift').read_text()
        direct=set(re.findall(r'(?:model\.tr\(|guideText\(|guideDisclosure\(|sectionTitle\(|foldHeader\(|levelSlider\(|toggleRow\(|tr\()"([^"\\]+)"',source))
        self.assertFalse(direct-set(catalogs[0]),direct-set(catalogs[0]))

class SliderAppearance(unittest.TestCase):
    def test_native_sliders_are_tick_free(self):
        import re
        for path in (ROOT/'Sources').glob('*.swift'):
            source=path.read_text()
            for match in re.finditer(r'\bSlider\s*\(',source):
                start=match.end(); depth=1; end=start
                while depth and end<len(source):
                    depth += (source[end]=='(') - (source[end]==')')
                    end+=1
                self.assertEqual(depth,0,path.name)
                self.assertNotRegex(source[start:end-1],r'\bstep\s*:',path.name)

if __name__=='__main__': unittest.main()
