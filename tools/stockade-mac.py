"""Build a locally signed STOCKADE edition from the installed Mac app."""
from pathlib import Path
import subprocess, shutil, plistlib
root = Path(__file__).resolve().parents[1]
src = Path('/Applications/Proliferate.app/Contents')
info = plistlib.loads((src/'Info.plist').read_bytes())
version = info['CFBundleShortVersionString']
if version != '0.3.3':
    raise SystemExit('Review the import dialog before patching '+version)
app = root/'dist'/('stockade-'+version)/'Proliferate STOCKADE.app'
if app.exists():
    raise SystemExit('Already exists: '+str(app))
web = Path('home/web/app')
view = web/'views/library.js'
js = (src/view).read_text()
port = root/'bridge/web/app'
ref = (port/'views/library.js').read_text()
def chunk(source, start):
    a = source.index(start)
    return source[a:source.index('\n}',a)+2]
handler = chunk(ref,'function prepareImport(').replace('chosenFormat = false','chosenFormat = Boolean(pre?.format)').replace('if (pre) { ta.value', 'if (pre?.format) fmt.value = pre.format;\n  if (pre) { ta.value')
js = js.replace(chunk(js,'function mobileImport('),handler).replace('mobileImport(d, pre)', 'prepareImport(d, pre)')
for marker in ['<div class="m-only m-file-row"', 'body: `<p>Paste an export']:
    original = next(line for line in js.splitlines() if marker in line)
    replacement = next(line for line in ref.splitlines() if ('data-open-file>' if 'm-only' in marker else 'body: `<p>Open a TOLARIA') in line)
    js = js.replace(original,replacement.replace('TOLARIA CSV','STOCKADE CSV'))
js = "import { parseTolariaCsv } from '../common/tolaria-csv.js';\n"+js.replace('loaded from TOLARIA','loaded from STOCKADE').replace('TOLARIA CSV or text deck','STOCKADE CSV or text deck')
app.parent.mkdir(parents=True,exist_ok=True)
subprocess.run(['ditto',src.parent,app],check=True)
dest = app/'Contents'
(dest/view).write_text(js)
shutil.copyfile(port/'common/tolaria-csv.js',dest/web/'common/tolaria-csv.js')
info.update(CFBundleIdentifier='local.euzkadie.proliferate.stockade',CFBundleName='Proliferate STOCKADE',CFBundleDisplayName='Proliferate STOCKADE')
(dest/'Info.plist').write_bytes(plistlib.dumps(info))
subprocess.run(['codesign','--force','--sign','-',app],check=True)
subprocess.run(['codesign','--verify','--deep','--strict',app],check=True)
print(app)
