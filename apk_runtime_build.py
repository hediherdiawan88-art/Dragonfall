"""Experimental standalone APK packaging using the user's existing matching Godot runtime.
No production key is reused. Input payload is Godot --export-pack Android payload.zip.
"""
import hashlib, io, struct, zipfile, pathlib, subprocess, tempfile, datetime, sys, os
from cryptography import x509
from cryptography.x509.oid import NameOID
from cryptography.hazmat.primitives import hashes, serialization
from cryptography.hazmat.primitives.asymmetric import rsa,padding
from PIL import Image
u16=lambda b,o:struct.unpack_from('<H',b,o)[0]
u32=lambda b,o:struct.unpack_from('<I',b,o)[0]
u64=lambda b,o:struct.unpack_from('<Q',b,o)[0]
p32=lambda n:struct.pack('<I',n)
p64=lambda n:struct.pack('<Q',n)
MAGIC=b'APK Sig Block 42'
PKG='id.hedi.dragonfall'
def lp(b):return p32(len(b))+b
def take(b,o):
 n=u32(b,o)
 assert o+4+n<=len(b)
 return b[o+4:o+4+n],o+4+n
def zip_offsets(b):
 e=b.rfind(b'PK\x05\x06')
 assert e>=0 and e+22+u16(b,e+20)==len(b)
 c=u32(b,e+16); assert c<=e
 return c,e
def apk_digest(a,cd,eocd):
 h=[]
 for region in [a,cd,eocd]:
  for j in range(0,len(region),1024*1024):
   chunk=region[j:j+1024*1024];h.append(hashlib.sha256(b'\xa5'+p32(len(chunk))+chunk).digest())
 return hashlib.sha256(b'\x5a'+p32(len(h))+b''.join(h)).digest()
def verify_v2(path):
 b=pathlib.Path(path).read_bytes();cd,e=zip_offsets(b)
 assert b[cd-16:cd]==MAGIC
 size=u64(b,cd-24);start=cd-size-8
 assert u64(b,start)==size
 o=start+8;v2=None
 while o<cd-24:
  n=u64(b,o); typ=u32(b,o+8)
  if typ==0x7109871a:v2=b[o+12:o+8+n]
  assert n>=4
  o+=8+n
 assert v2 is not None and o==cd-24
 signers,end=take(v2,0);assert end==len(v2)
 signer,end=take(signers,0);assert end==len(signers)
 sd,o=take(signer,0);ss,o=take(signer,o);pub,o=take(signer,o);assert o==len(signer)
 ds,o=take(sd,0);cs,o=take(sd,o);attrs,o=take(sd,o);assert not any(sd[o:])
 dr,end=take(ds,0);dig,end2=take(dr,4);alg=u32(dr,0)
 sr,end=take(ss,0);sig,end2=take(sr,4);assert u32(sr,0)==alg
 cert,end=take(cs,0)
 c=x509.load_der_x509_certificate(cert);public=c.public_key();assert public.public_bytes(serialization.Encoding.DER,serialization.PublicFormat.SubjectPublicKeyInfo)==pub
 if alg==0x0103:public.verify(sig,sd,padding.PKCS1v15(),hashes.SHA256())
 elif alg==0x0101:public.verify(sig,sd,padding.PSS(mgf=padding.MGF1(hashes.SHA256()),salt_length=32),hashes.SHA256())
 else:raise ValueError(hex(alg))
 end=bytearray(b[e:]);struct.pack_into('<I',end,16,start)
 assert apk_digest(b[:start],b[cd:e],bytes(end))==dig
 return c.fingerprint(hashes.SHA256()).hex()
def sign_v2(src,dst,keypath):
 b=pathlib.Path(src).read_bytes();cd,e=zip_offsets(b)
 keyfile=pathlib.Path(keypath)
 if keyfile.exists():
  key=serialization.load_pem_private_key(keyfile.read_bytes(),None)
  cert=x509.load_pem_x509_certificate(keyfile.with_suffix('.crt').read_bytes())
 else:
  key=rsa.generate_private_key(public_exponent=65537,key_size=2048)
  name=x509.Name([x509.NameAttribute(NameOID.COMMON_NAME,'Dragonfall Android Test')])
  now=datetime.datetime.now(datetime.timezone.utc)
  cert=x509.CertificateBuilder().subject_name(name).issuer_name(name).public_key(key.public_key()).serial_number(x509.random_serial_number()).not_valid_before(now-datetime.timedelta(days=1)).not_valid_after(now+datetime.timedelta(days=3650)).sign(key,hashes.SHA256())
  keyfile.write_bytes(key.private_bytes(serialization.Encoding.PEM,serialization.PrivateFormat.PKCS8,serialization.NoEncryption()))
  os.chmod(keyfile,0o600);keyfile.with_suffix('.crt').write_bytes(cert.public_bytes(serialization.Encoding.PEM))
 digest=apk_digest(b[:cd],b[cd:e],b[e:]);alg=p32(0x0103)
 sd=lp(lp(alg+lp(digest)))+lp(lp(cert.public_bytes(serialization.Encoding.DER)))+lp(b'')
 signature=key.sign(sd,padding.PKCS1v15(),hashes.SHA256())
 pub=key.public_key().public_bytes(serialization.Encoding.DER,serialization.PublicFormat.SubjectPublicKeyInfo)
 signer=lp(sd)+lp(lp(alg+lp(signature)))+lp(pub)
 pair=p32(0x7109871a)+lp(lp(signer));pairs=p64(len(pair))+pair
 size=len(pairs)+24;block=p64(size)+pairs+p64(size)+MAGIC
 end=bytearray(b[e:]);struct.pack_into('<I',end,16,cd+len(block))
 pathlib.Path(dst).write_bytes(b[:cd]+block+b[cd:e]+end)
 return verify_v2(dst)
def parse_pool(b,o=8):
 assert u16(b,o)==1 and u16(b,o+2)==28 and u32(b,o+12)==0 and not u32(b,o+16)&256
 n=u32(b,o+8);start=u32(b,o+20)
 strings=[]
 for i in range(n):
  p=o+start+u32(b,o+28+4*i);nchars=u16(b,p)
  strings.append(b[p+2:p+2+2*nchars].decode('utf-16le'))
 return strings,o+u32(b,o+4)
def make_pool(strings):
 offsets=[];data=b''
 for s in strings:
  offsets.append(len(data));v=s.encode('utf16le' if False else 'utf-16le');data+=struct.pack('<H',len(v)//2)+v+b'\0\0'
 data+=b'\0'*((-len(data))%4)
 start=28+4*len(strings)
 return struct.pack('<HHIIIIII',1,28,start+len(data),len(strings),0,0,start,0)+b''.join(p32(x) for x in offsets)+data
def patch_manifest(b):
 ss,end=parse_pool(b)
 old='id.hedi.glowstead.zoom'
 assert old in ss and 'mobile' in ss
 ss=[s.replace(old,PKG) if old in s else ('0.2.0' if s=='1.10.2' else ('gl_compatibility' if s=='mobile' else s)) for s in ss]
 labelidx=len(ss);ss.append('Dragonfall')
 startupidx=len(ss);ss.append(PKG+'.androidx-startup')
 tail=bytearray(b[end:]);o=0;provider_count=0
 while o<len(tail):
  t,h,size=struct.unpack_from('<HHI',tail,o);assert size>0
  if t==0x102:
   name=ss[u32(tail,o+20)]
   start,asz,count=struct.unpack_from('<HHH',tail,o+24)
   if name=='provider':provider_count+=1
   for i in range(count):
    p=o+16+start+i*asz; an=ss[u32(tail,p+4)]
    if name=='manifest' and an=='versionCode':struct.pack_into('<I',tail,p+16,2)
    if name=='application' and an=='label':
     struct.pack_into('<I',tail,p+8,labelidx);tail[p+15]=3;struct.pack_into('<I',tail,p+16,labelidx)
    if name=='provider' and provider_count==2 and an=='authorities':
     struct.pack_into('<I',tail,p+8,startupidx);struct.pack_into('<I',tail,p+16,startupidx)
  o+=size
 new=make_pool(ss)+tail
 return struct.pack('<HHI',3,8,len(new)+8)+new
def sparse_index(payload,header):
 lines=[]
 for n,content in payload.items():
  path=n.encode();path+=b'\0'*((-len(path))%4)
  lines.append(p32(len(path))+path+struct.pack('<QQ16sI',0,len(content),hashlib.md5(content).digest(),0))
 return header+p32(len(lines))+b''.join(lines)
def aligned_write(z,name,data,stored=False,align=4):
 i=zipfile.ZipInfo(name);i.compress_type=zipfile.ZIP_STORED if stored else zipfile.ZIP_DEFLATED
 if stored:
  pos=z.fp.tell()+30+len(name.encode())
  extra=(-pos)%align
  if extra and extra<4:extra+=align
  if extra:i.extra=struct.pack('<HH',0xD935,extra-4)+b'\0'*(extra-4)
 z.writestr(i,data)
def brand_images(logo,source):
 with tempfile.TemporaryDirectory() as t:
  out=pathlib.Path(t)/'icon.webp'
  cache={}
  for n in source.namelist():
   if n.endswith('.webp') and (n.startswith('res/mipmap') or '/splash_' in n):
    old=Image.open(io.BytesIO(source.read(n)));w,h=old.size
    key=(w,h,'background' in n,'monochrome' in n)
    if key not in cache:
     if key[2]:subprocess.run(['magick','-size',f'{w}x{h}','xc:#0d1627',str(out)],check=True)
     else:
      png=pathlib.Path(t)/'icon.png'
      subprocess.run(['inkscape',str(logo),'--export-type=png','--export-filename='+str(png),'--export-width='+str(w),'--export-height='+str(h)],check=True,stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL)
      Image.open(png).save(out,format='WEBP',lossless=True)
     cache[key]=out.read_bytes()
    yield n,cache[key]
def build(base,payloadfile,logo,out,key):
 old=zipfile.ZipFile(base);p=zipfile.ZipFile(payloadfile)
 payload={n:p.read(n) for n in p.namelist()}
 assert 'project.binary' in payload and 'game.gdc' in payload and 'depths.gdc' in payload
 assert not any(n.startswith('/') or '..' in pathlib.PurePosixPath(n).parts for n in payload)
 oldindex=old.read('assets/assets.sparsepck');assert oldindex[:4]==b'GDPC' and u32(oldindex,4)==4 and u32(oldindex,20)==6 and u64(oldindex,32)==104
 sparse=sparse_index(payload,oldindex[:104])
 icons=dict(brand_images(logo,old))
 unsigned=str(out)+'.unsigned'
 with zipfile.ZipFile(unsigned,'w',compression=zipfile.ZIP_DEFLATED,compresslevel=6) as z:
  for i in old.infolist():
   n=i.filename
   if n.startswith('assets/') and not n.startswith('assets/dexopt/'):continue
   if n.startswith('META-INF/') and n.upper().endswith(('.SF','.RSA','.DSA','.EC','MANIFEST.MF')):continue
   d=icons.get(n)
   if d is None:d=old.read(n)
   if n=='AndroidManifest.xml':d=patch_manifest(d)
   aligned_write(z,n,d,i.compress_type==zipfile.ZIP_STORED,16384 if n.startswith('lib/') else 4)
  for n,d in payload.items():aligned_write(z,'assets/'+n,d)
  aligned_write(z,'assets/assets.sparsepck',sparse)
  args=['--xr_mode_regular','--xr-mode','off','--fullscreen','--rendering-method','gl_compatibility','--background_color','#000000']
  aligned_write(z,'assets/_cl_',p32(len(args))+b''.join(lp(x.encode()) for x in args))
 fp=sign_v2(unsigned,out,key)
 pathlib.Path(unsigned).unlink()
 with zipfile.ZipFile(out) as z:
  assert z.testzip() is None
  assert z.read('assets/project.binary')==payload['project.binary']
  assert z.read('assets/game.gdc')==payload['game.gdc']
  assert z.read('assets/depths.gdc')==payload['depths.gdc']
  ss,_=parse_pool(z.read('AndroidManifest.xml'))
  assert PKG in ss and 'Dragonfall' in ss and 'gl_compatibility' in ss and not any('id.hedi.glowstead' in a for a in ss)
  index=z.read('assets/assets.sparsepck');n=u32(index,104);o=108;assert n==len(payload)
  for j in range(n):
   size=u32(index,o);o+=4;name=index[o:o+size].rstrip(b'\0').decode();o+=size
   offset,length,md,flags=struct.unpack_from('<QQ16sI',index,o);o+=36
   d=z.read('assets/'+name);assert offset==0 and flags==0 and length==len(d) and hashlib.md5(d).digest()==md
  assert o==len(index)
 print('APK V2 VERIFIED',fp,'payload files',len(payload),'bytes',pathlib.Path(out).stat().st_size)
if __name__=='__main__':
 if sys.argv[1]=='verify':print('verified',verify_v2(sys.argv[2]))
 else:build(*sys.argv[1:])
