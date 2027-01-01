import ctypes
import os
from pathlib import Path
import plistlib
import subprocess
import tempfile
import zipfile

with tempfile.TemporaryDirectory() as tmp:
    lib = Path(tmp) / 'ipa.so'
    subprocess.run([os.environ.get('CC', 'cc'), '-Wall', '-Wextra', '-std=c99', '-shared', '-fPIC',
                    'src/Core/ik_ipa.c', '-lz', '-o', lib], check=True)
    read = ctypes.CDLL(str(lib)).ik_ipa_info
    read.argtypes = [ctypes.c_char_p, ctypes.POINTER(ctypes.c_size_t)]
    read.restype = ctypes.c_void_p
    free = ctypes.CDLL(None).free
    free.argtypes = [ctypes.c_void_p]
    free.restype = None
    ipa = Path(tmp) / 'sample.ipa'

    def manifest():
        length = ctypes.c_size_t()
        ptr = read(bytes(ipa), ctypes.byref(length))
        if not ptr:
            assert not length.value
            return None
        try:
            return ctypes.string_at(ptr, length.value)
        finally:
            free(ptr)

    data = plistlib.dumps({'CFBundleIdentifier': 'test.app'}, fmt=plistlib.FMT_BINARY)
    for method in (zipfile.ZIP_STORED, zipfile.ZIP_DEFLATED):
        with zipfile.ZipFile(ipa, 'w', compression=method) as archive:
            archive.comment = b'test'
            archive.writestr('Payload/Example.app/Watch/Test.app/Info.plist', b'nested')
            archive.writestr('Payload/Example.app/Info.plist', data)
        assert manifest() == data
        original = ipa.read_bytes()
        for length in (0, 3, 21, 22, len(original) - 1):
            ipa.write_bytes(original[:length])
            assert manifest() is None
        bad = bytearray(original)
        bad[bad.rfind(b'PK\x01\x02') + 16] ^= 1
        ipa.write_bytes(bad)
        assert manifest() is None

    with zipfile.ZipFile(ipa, 'w', compression=zipfile.ZIP_DEFLATED) as archive:
        archive.writestr('Payload/Example.app/Info.plist', b'x' * 262145)
    assert manifest() is None

    import struct
    arch = ctypes.CDLL(str(lib)).ik_ipa_architectures
    arch.argtypes = [ctypes.c_char_p, ctypes.c_char_p]
    arch.restype = ctypes.c_uint
    for header, expected in [
        (struct.pack('<II', 0xfeedface, 12), 1),
        (struct.pack('<II', 0xfeedfacf, 0x100000c), 2),
        (struct.pack('>III16xI16x', 0xcafebabe, 2, 12, 0x100000c), 3),
        (struct.pack('>II', 0xcafebabe, 0xffffffff), 0),
        (b'bad', 0)
    ]:
        for method in (zipfile.ZIP_STORED, zipfile.ZIP_DEFLATED):
            with zipfile.ZipFile(ipa, 'w', compression=method) as archive:
                archive.writestr('Payload/Example.app/Example', header)
            assert arch(bytes(ipa), b'Example') == expected
            assert arch(bytes(ipa), b'Missing') == 0
