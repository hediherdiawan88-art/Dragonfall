"""Rebuild the asset archive parts checked into this private repository and verify each archive."""
from pathlib import Path
import hashlib,io,zipfile
root=Path(__file__).resolve().parent.parent
expected={"assets-01.zip":"fd08f8d03a093f21fb09b70e295b8dc411995ec48b9a4ab51c3c3b12418559ee","assets-02.zip":"f1491befe3cecbe4a90c617a350af4e6644988f81db14ed33c1d8c1acf40a7b9"}
for name,sha in expected.items():
 parts=sorted((root/"asset-bundles").glob(name+".part*"))
 if not parts:raise SystemExit("Missing asset bundle: "+name)
 raw=b"".join(p.read_bytes() for p in parts)
 if hashlib.sha256(raw).hexdigest()!=sha:raise SystemExit("Asset checksum mismatch: "+name)
 with zipfile.ZipFile(io.BytesIO(raw)) as z:
  assert z.testzip() is None
  for n in z.namelist():
   path=root/n
   if not path.resolve().is_relative_to((root/"assets").resolve()):raise SystemExit("Unsafe archive path")
  z.extractall(root)
 print("Restored",name,len(raw),"bytes")
