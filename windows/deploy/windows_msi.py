"""Build an x64, per-machine MSI from the CMake install tree."""
from pathlib import Path
import hashlib, struct, subprocess, sys
import xml.etree.ElementTree as et

root = Path(__file__).resolve().parents[2]
stage = Path(sys.argv[1]).resolve()
version = Path(__file__).with_name('windows.version').read_text(encoding='ascii').strip()
out = root/'releases'/'windows'/version
out.mkdir(parents=True,exist_ok=True)
wix = root/'tools/wix4/tools/net6.0/any/wix.dll'
work = root/'build-win64'/('msi-'+version)
work.mkdir(parents=True,exist_ok=True)
doc = et.Element('Wix',xmlns='http://wixtoolset.org/schemas/v4/wxs')
add = et.SubElement
pkg = add(doc,'Package',Name='AlzheimerVPN',Manufacturer='AlzheimerVPN',
          Version=version,UpgradeCode='779E8862-544B-4E9B-A79F-6760DC921B6E',Scope='perMachine',
          Language='1033',InstallerVersion='500')
add(pkg,'MajorUpgrade',DowngradeErrorMessage='A newer version of AlzheimerVPN is already installed.')
add(pkg,'MediaTemplate',EmbedCab='yes')
add(pkg,'Icon',Id='alz.ico',SourceFile=str(root/'AlzheimerVPN/client/images/alz.ico'))
add(pkg,'Property',Id='ARPPRODUCTICON',Value='alz.ico')
add(pkg,'Property',Id='ARPURLINFOABOUT',Value='https://t.me/AlzheimerVPN')
programs=add(pkg,'StandardDirectory',Id='ProgramFiles64Folder')
target=add(programs,'Directory',Id='INSTALLFOLDER',Name='AlzheimerVPN')
add(pkg,'StandardDirectory',Id='ProgramMenuFolder')
feature=add(pkg,'Feature',Id='Product',Title='AlzheimerVPN',Level='1')
dirs={stage:target}
def ident(path):
    return hashlib.sha256(path.relative_to(stage).as_posix().lower().encode()).hexdigest()[:24]
def directory(path):
    if path not in dirs:
        dirs[path]=add(directory(path.parent),'Directory',Id='D'+ident(path),Name=path.name)
    return dirs[path]
for required in ['AlzheimerVPN.exe','AlzheimerVPN-service.exe','wintun.dll','agw.dll','tunnel.dll','amnezia_xray.dll','openvpn.exe','tun2socks.exe','geoip.dat','geosite.dat','Qt6Quick.dll','plugins/platforms/qwindows.dll','plugins/tls/qopensslbackend.dll','LICENSE.txt']:
    if not (stage/required).is_file(): raise RuntimeError('Missing '+required)
# Windows service and tray client must not allocate a console on startup.
for name in ('AlzheimerVPN.exe', 'AlzheimerVPN-service.exe'):
    binary = (stage/name).read_bytes()
    pe = struct.unpack_from('<I', binary, 60)[0]
    if (binary[pe:pe+4] != bytes([80,69,0,0]) or
        struct.unpack_from('<H', binary, pe+4)[0] != 0x8664 or
        struct.unpack_from('<H', binary, pe+92)[0] != 2):
        raise RuntimeError(f'{name} must be a Windows GUI x64 binary')
for f in sorted(stage.rglob('*')):
    if f.name.lower() in {'icuuc.dll','vc_redist.x64.exe'}: continue
    if not f.is_file() or f.suffix.lower() in {'.pdb','.lib','.exp','.cmd','.bat','.log','.ilk','.iobj','.ipdb'}: continue
    if f.name.startswith('.env') or f.suffix.lower() in {'.key','.dpapi','.crt','.ovpn','.jks','.ini','.kdbx','.token','.pem','.pfx','.jks','.p12','.dpapi','.conf'} and f.name!='qt.conf':
        raise RuntimeError('Review unexpected file '+str(f))
    id=ident(f)
    comp=add(directory(f.parent),'Component',Id='C'+id,Guid='*',Bitness='always64')
    add(feature,'ComponentRef',Id='C'+id)
    file=add(comp,'File',Id='F'+id,Source=str(f),KeyPath='yes')
    if f.name=='AlzheimerVPN.exe':
        add(file,'Shortcut',Id='MenuShortcut',Directory='ProgramMenuFolder',Name='AlzheimerVPN',
            Advertise='yes',WorkingDirectory='INSTALLFOLDER',Icon='alz.ico')
    if f.name=='AlzheimerVPN-service.exe':
        service=add(comp,'ServiceInstall',Id='InstallService',Name='AlzheimerVPN-service',
                    DisplayName='AlzheimerVPN Service',Description='AlzheimerVPN tunnel service',
                    Start='auto',Type='ownProcess',ErrorControl='normal',Vital='yes')
        for name in ['BFE','nsi']:add(service,'ServiceDependency',Id=name)
        add(comp,'ServiceControl',Id='ManageService',Name='AlzheimerVPN-service',
            Start='install',Stop='both',Remove='uninstall',Wait='yes')
src=work/'windows.wxs'
et.ElementTree(doc).write(src,encoding='utf-8',xml_declaration=True)
artifact=out/f'AlzheimerVPN-{version}-windows-x64.msi'
subprocess.run(['dotnet',str(wix),'build',str(src),'-arch','x64','-pdbtype','none',
                '-intermediateFolder',str(work),'-o',str(artifact)],cwd=work,check=True)
print(artifact,hashlib.sha256(artifact.read_bytes()).hexdigest())
