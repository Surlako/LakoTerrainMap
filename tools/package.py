"""Build a WowUp-compatible release using only the replacement HFWM artwork."""
import argparse,hashlib,json,pathlib,re,shutil,struct,tempfile,urllib.request,zipfile
import xml.etree.ElementTree as ET

ROOT=pathlib.Path(__file__).resolve().parents[1]
parser=argparse.ArgumentParser()
parser.add_argument('--version',required=True)
parser.add_argument('--art-archive',type=pathlib.Path)
args=parser.parse_args()
if not re.fullmatch(r'\d+\.\d+\.\d+',args.version):raise SystemExit('Version must be major.minor.patch')
source=ROOT/'LakoTerrainMap'
out=ROOT/'dist';out.mkdir(exist_ok=True)
archive_name=f'LakoTerrainMap-v{args.version}-forever.zip'

pin=json.loads((ROOT/'art-source.json').read_text())
if args.art_archive:
    art=args.art_archive
else:
    cache=ROOT/'.art-cache';cache.mkdir(exist_ok=True)
    art=cache/pin['cache_file']
    if not art.exists():
        request=urllib.request.Request(pin['url'],headers={'User-Agent':'LakoTerrainMap-release'})
        with urllib.request.urlopen(request,timeout=300) as response,art.open('wb') as f:
            shutil.copyfileobj(response,f)
if hashlib.sha256(art.read_bytes()).hexdigest()!=pin['sha256']:
    raise SystemExit('Pinned replacement artwork archive checksum mismatch')

with tempfile.TemporaryDirectory() as tmp:
    stage=pathlib.Path(tmp)/'LakoTerrainMap'
    shutil.copytree(source,stage,ignore=shutil.ignore_patterns('Art'))
    expected={f'{folder}/{stem}{i}.blp' for folder,stem in [
        ('AzerothHD','azerothhd'),('KalimdorHD','kalimdorhd'),
        ('EasternKingdomsHD','easternkingdomshd')] for i in range(1,705)}
    with zipfile.ZipFile(art) as z:
        copied=set()
        for info in z.infolist():
            p=pathlib.PurePosixPath(info.filename)
            if not (len(p.parts)==4 and p.parts[:2]==('HighFidelityWorldMap_Art_Forever','WorldMap')):continue
            if '..' in p.parts or p.is_absolute():raise SystemExit('Invalid art path')
            rel='/'.join(p.parts[2:])
            if rel not in expected:continue
            if rel in copied:raise SystemExit('Duplicate art tile: '+rel)
            data=z.read(info)
            if data[:4]!=b'BLP2' or struct.unpack_from('<II',data,12)!=(256,256):
                raise SystemExit('Invalid replacement tile: '+rel)
            target=stage/'Art'/pathlib.Path(*p.parts[2:]);target.parent.mkdir(parents=True,exist_ok=True)
            target.write_bytes(data);copied.add(rel)
    count=len(copied)
    if copied!=expected:raise SystemExit(f'Expected 2112 replacement textures, found {count}')
    for toc in stage.glob('*.toc'):
        toc.write_text(re.sub(r'^## Version:.*$',f'## Version: {args.version}',toc.read_text(),flags=re.M))
    addon=stage/'Addon.lua'
    addon.write_text(re.sub(r'ns.VERSION="[^"]+"',f'ns.VERSION="{args.version}"',addon.read_text(),count=1))
    ET.parse(stage/'Templates.xml')
    for toc in stage.glob('*.toc'):
        for line in toc.read_text().splitlines():
            if line.strip() and not line.startswith('#'):
                if not (stage/line.strip().replace('\\','/')).is_file():raise SystemExit('Missing TOC file: '+line)
    build_info=json.loads((stage/'Build-Info.json').read_text())
    build_info['version']=args.version
    build_info['sha256']={p.name:hashlib.sha256(p.read_bytes()).hexdigest() for p in stage.glob('*.lua')}
    (stage/'Build-Info.json').write_text(json.dumps(build_info,indent=2)+'\n')
    dest=out/archive_name
    with zipfile.ZipFile(dest,'w',zipfile.ZIP_DEFLATED,compresslevel=5) as z:
        for f in sorted(stage.rglob('*')):
            if f.is_file():z.write(f,f.relative_to(stage.parent))
with zipfile.ZipFile(dest) as z:
    if z.testzip() is not None:raise SystemExit('Release archive integrity check failed')
    if f'## Version: {args.version}' not in z.read('LakoTerrainMap/LakoTerrainMap_Forever.toc').decode():
        raise SystemExit('TOC version mismatch')
metadata={'releases':[{'filename':archive_name,'nolib':False,'metadata':[{'flavor':'forever','interface':16001}]}]}
(out/'release.json').write_text(json.dumps(metadata,indent=2)+'\n')
notes=f'''Individual zone maps using minimap terrain artwork, exploration desaturation and mouse-wheel zoom.

Install or update in WowUp using https://github.com/Surlako/LakoTerrainMap .

Press M for the map; /ltm opens settings. Disable LakoMap, OpenMap and HFWM while using this addon.

This is an early test build. Offline checks passed; live-client testing is still needed. Ironforge, Undercity and unsupported maps retain Blizzard's maps.
'''
if (ROOT/'RELEASE-NOTES.md').is_file():
    notes=(ROOT/'RELEASE-NOTES.md').read_text()+'\n\n'+notes
(out/'RELEASE-NOTES.md').write_text(notes)
(out/'SHA256SUMS.txt').write_text(f'{hashlib.sha256(dest.read_bytes()).hexdigest()}  {archive_name}\n')
print(f'Validated {dest.name}: {dest.stat().st_size} bytes, {count} textures')
