#!/usr/bin/env python3
"""Fetch the pinned official Apple Silicon engine only on explicit --download."""
from pathlib import Path
import argparse,hashlib,json,os,subprocess,tarfile,tempfile
root=Path(__file__).resolve().parent.parent
meta=json.loads((root/'Resources/tectonic-release.json').read_text())
target=root/'.vendor/tectonic/tectonic'
parser=argparse.ArgumentParser();parser.add_argument('--download',action='store_true');args=parser.parse_args()
def digest(path):return hashlib.sha256(path.read_bytes()).hexdigest()
if target.is_file() and digest(target)==meta['binarySHA256']:
    print(target);raise SystemExit(0)
if not args.download:raise SystemExit('Prepare the included engine explicitly: python3 script/prepare_engine.py --download')
with tempfile.TemporaryDirectory(prefix='Naberius-engine-') as work:
    archive=Path(work)/'engine.tar.gz'
    subprocess.run(['/usr/bin/curl','--fail','--location','--proto','=https','--tlsv1.2','--connect-timeout','15','--max-time','180','--retry','2',meta['url'],'-o',str(archive)],check=True)
    if archive.stat().st_size>40*1024*1024 or digest(archive)!=meta['archiveSHA256']:raise SystemExit('Engine archive integrity check failed')
    with tarfile.open(archive) as tar:
        members=tar.getmembers()
        if len(members)!=1 or members[0].name!='tectonic' or not members[0].isfile() or members[0].size>128*1024*1024:raise SystemExit('Unexpected engine archive')
        data=tar.extractfile(members[0]).read()
    if hashlib.sha256(data).hexdigest()!=meta['binarySHA256']:raise SystemExit('Engine executable integrity check failed')
    target.parent.mkdir(parents=True,exist_ok=True)
    temporary=target.with_suffix('.incoming');temporary.write_bytes(data);os.chmod(temporary,0o755);os.replace(temporary,target)
print(target)
