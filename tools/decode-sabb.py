#!/usr/bin/env python3
"""Decode the preserved Vampire's Empire SABB executable to analysis/generated/."""
from pathlib import Path
import struct
import argparse
import hashlib
import json

ORIGINAL_SHA="f72b702fe2b8a1d00024376e99ca3c175bae226f3d500518ac4603d53bd3fc11"
PAYLOAD_SHA="a75349fd0faaa113675724ac551c9a7e2793c699f7a113f3c3b53429757eecb8"

def sha(blob):
    return hashlib.sha256(blob).hexdigest()

def unpack(code):
    p=0xe8
    if len(code)<p+16:
        raise ValueError("truncated SABB header")
    packed,size,checksum=struct.unpack_from(">III",code,p)
    p+=12+packed
    if packed%4 or p>len(code) or not 0<size<=0x80000:
        raise ValueError("invalid packed or output length")
    out=bytearray(size)
    pos=size
    def word():
        nonlocal p,checksum
        p-=4
        if p<0xf4:
            raise ValueError("input exhausted")
        v=struct.unpack_from(">I",code,p)[0]
        checksum^=v
        return v
    buffer=word()
    def bit():
        nonlocal buffer
        carry=buffer&1
        buffer>>=1
        if not buffer:
            v=word()
            carry=v&1
            buffer=(v>>1)|0x80000000
        return carry
    def bits(n):
        v=0
        for _ in range(n):
            v=(v<<1)|bit()
        return v
    while pos>0:
        distance=None
        if not bit():
            if not bit():
                n=bits(3)+1
            else:
                n,distance=2,bits(8)
        else:
            t=bits(2)
            if t==3:
                n=bits(8)+9
            elif t<2:
                n,distance=t+3,bits(9+t)
            else:
                n,distance=bits(8)+1,bits(12)
        if n>pos or (distance is not None and not 0<distance<=size-pos):
            raise ValueError("invalid output run")
        for _ in range(n):
            pos-=1
            out[pos]=bits(8) if distance is None else out[pos+distance]
    if checksum:
        raise ValueError(f"checksum mismatch {checksum:08x}")
    return bytes(out)

def decode(original):
    if sha(original)!=ORIGINAL_SHA:
        raise ValueError("unsupported original SHA-256")
    code=original[36:36+struct.unpack_from(">I",original,32)[0]*4]
    payload=unpack(code)
    if sha(payload)!=PAYLOAD_SHA:
        raise ValueError("unexpected decoded image")
    return payload

def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--repo",type=Path,default=Path.cwd())
    root=parser.parse_args().repo.resolve()
    meta=json.loads((root/"demo.json").read_text())
    source=(root/meta["original"]["path"]).resolve()
    if source.parent!=(root/"original").resolve():
        raise ValueError("original must be under original/")
    payload=decode(source.read_bytes())
    directory=root/"analysis/generated/sabb"
    directory.mkdir(parents=True,exist_ok=True)
    (directory/"payload.raw").write_bytes(payload)
    report={"original_sha256":ORIGINAL_SHA,"size_bytes":len(payload),"sha256":sha(payload),"load_address":0x3f000,"entry":0x5d000}
    (directory/"report.json").write_text(json.dumps(report,indent=2)+"\n")
    print("SABB decoded; checksum and SHA-256 verified:",len(payload),"bytes")

if __name__=="__main__":
    main()
