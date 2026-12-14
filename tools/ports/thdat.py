"""Lector minimo de los archivos .dat de los Touhou 6 a 16 (PBG3, PBG4, PBGZ y THA1), para sacar thbgm.fmt y musiccmt.txt.

Sigue el formato que documenta thtk (https://github.com/thpatch/thtk): cifrado por bloques (th_decrypt), LZSS con
diccionario de 0x2000 y la lista de archivos de cada version. Lo usa tools/ports/touhou_music.py.
"""
import struct
import sys


def th_decrypt(data, key, step, block, limit):
    data = bytearray(data)
    size = len(data)
    pos = 0
    increment = (block >> 1) + (block & 1)
    if size < (block >> 2):
        size = 0
    else:
        size -= ((size % block) if (size % block) < (block >> 2) else 0) + size % 2
    if limit % block != 0:
        limit = limit + (block - (limit % block))
    end = min(size, limit)
    while pos < end:
        if end - pos < block:
            block = end - pos
            increment = (block >> 1) + (block & 1)
        temp = bytearray(block)
        inp = pos
        out = block - 1
        while out > 0:
            temp[out] = data[inp] ^ key
            out -= 1
            temp[out] = data[inp + increment] ^ ((key + step * increment) & 0xff)
            out -= 1
            inp += 1
            key = (key + step) & 0xff
        if block & 1:
            temp[out] = data[inp] ^ key
            key = (key + step) & 0xff
        key = (key + step * increment) & 0xff
        data[pos:pos + block] = temp
        pos += block
    return bytes(data)


class Bits:
    def __init__(self, data):
        self.data, self.pos, self.bit = data, 0, 0

    def read(self, n):
        v = 0
        for _ in range(n):
            if self.pos >= len(self.data):
                return None
            b = (self.data[self.pos] >> (7 - self.bit)) & 1
            self.bit += 1
            if self.bit == 8:
                self.bit, self.pos = 0, self.pos + 1
            v = (v << 1) | b
        return v


def unlzss(data, size):
    bits = Bits(data)
    dic = bytearray(0x2000)
    head = 1
    out = bytearray()
    while len(out) < size:
        flag = bits.read(1)
        if flag is None:
            break
        if flag:
            c = bits.read(8)
            if c is None:
                break
            out.append(c)
            dic[head] = c
            head = (head + 1) & 0x1fff
        else:
            off = bits.read(13)
            if not off:
                break
            ln = bits.read(4)
            if ln is None:
                break
            for i in range(ln + 3):
                c = dic[(off + i) & 0x1fff]
                out.append(c)
                dic[head] = c
                head = (head + 1) & 0x1fff
    return bytes(out)


# THA1: las claves de cada archivo, segun el juego. th95 = TH10 y TH11; th14 = TH14, TH15 y TH16
TH95_PARAMS = {
    'th95': [(0x1b, 0x37, 0x40, 0x2800), (0x51, 0xe9, 0x40, 0x3000), (0xc1, 0x51, 0x80, 0x3200), (0x03, 0x19, 0x400, 0x7800),
             (0xab, 0xcd, 0x200, 0x2800), (0x12, 0x34, 0x80, 0x3200), (0x35, 0x97, 0x80, 0x2800), (0x99, 0x37, 0x400, 0x2000)],
    'th12': [(0x1b, 0x73, 0x40, 0x3800), (0x51, 0x9e, 0x40, 0x4000), (0xc1, 0x15, 0x400, 0x2c00), (0x03, 0x91, 0x80, 0x6400),
             (0xab, 0xdc, 0x80, 0x6e00), (0x12, 0x43, 0x200, 0x3c00), (0x35, 0x79, 0x400, 0x3c00), (0x99, 0x7d, 0x80, 0x2800)],
    'th13': [(0x1b, 0x73, 0x100, 0x3800), (0x12, 0x43, 0x200, 0x3e00), (0x35, 0x79, 0x400, 0x3c00), (0x03, 0x91, 0x80, 0x6400),
             (0xab, 0xdc, 0x80, 0x6e00), (0x51, 0x9e, 0x100, 0x4000), (0xc1, 0x15, 0x400, 0x2c00), (0x99, 0x7d, 0x80, 0x4400)],
    'th14': [(0x1b, 0x73, 0x100, 0x3800), (0x12, 0x43, 0x200, 0x3e00), (0x35, 0x79, 0x400, 0x3c00), (0x03, 0x91, 0x80, 0x6400),
             (0xab, 0xdc, 0x80, 0x7000), (0x51, 0x9e, 0x100, 0x4000), (0xc1, 0x15, 0x400, 0x2c00), (0x99, 0x7d, 0x80, 0x4400)],
}


def th95_entries(raw):
    head = th_decrypt(raw[:16], 0x1b, 0x37, 0x10, 0x10)
    magic, size, zsize, count = struct.unpack('<4sIII', head)
    assert magic == b'THA1', magic
    size, zsize, count = (size - 123456789) & 0xffffffff, (zsize - 987654321) & 0xffffffff, (count - 135792468) & 0xffffffff
    table = th_decrypt(raw[len(raw) - zsize:], 0x3e, 0x9b, 0x80, zsize)
    table = unlzss(table, size)
    entries, p = [], 0
    for _ in range(count):
        end = table.index(b'\0', p)
        name = table[p:end].decode('ascii', 'replace')
        p = end + 1
        p = (p + 3) & ~3
        off, fsize, _z = struct.unpack_from('<III', table, p)
        p += 12
        entries.append([name, off, fsize])
    entries.sort(key=lambda e: e[1])
    for i, e in enumerate(entries):
        nxt = entries[i + 1][1] if i + 1 < len(entries) else len(raw) - zsize
        e.append(nxt - e[1])
    return entries


def th95_read(raw, entry, game='th95'):
    name, off, size, zsize = entry
    idx = sum(name.encode('ascii')) & 7
    key, step, block, limit = TH95_PARAMS[game][idx]
    data = th_decrypt(raw[off:off + zsize], key, step, block, limit)
    return data if zsize == size else unlzss(data, size)


def _plain_entries(table, count):
    entries, p = [], 0
    for _ in range(count):
        end = table.index(b'\0', p)
        name = table[p:end].decode('ascii', 'replace')
        p = end + 1
        off, size, _z = struct.unpack_from('<III', table, p)
        p += 12
        entries.append([name, off, size])
    return entries


def _with_zsize(entries, end):
    entries.sort(key=lambda e: e[1])
    for i, e in enumerate(entries):
        e.append((entries[i + 1][1] if i + 1 < len(entries) else end) - e[1])
    return entries


TH08_PARAMS = {
    'th08': [(0x4d, 0x1b, 0x37, 0x40, 0x2000), (0x54, 0x51, 0xe9, 0x40, 0x3000), (0x41, 0xc1, 0x51, 0x1400, 0x2000),
             (0x4a, 0x03, 0x19, 0x1400, 0x7800), (0x45, 0xab, 0xcd, 0x200, 0x1000), (0x57, 0x12, 0x34, 0x400, 0x2800),
             (0x2d, 0x35, 0x97, 0x80, 0x2800), (0x2a, 0x99, 0x37, 0x400, 0x1000)],
    'th09': [(0x4d, 0x1b, 0x37, 0x40, 0x2800), (0x54, 0x51, 0xe9, 0x40, 0x3000), (0x41, 0xc1, 0x51, 0x400, 0x400),
             (0x4a, 0x03, 0x19, 0x400, 0x400), (0x45, 0xab, 0xcd, 0x200, 0x1000), (0x57, 0x12, 0x34, 0x400, 0x400),
             (0x2d, 0x35, 0x97, 0x80, 0x2800), (0x2a, 0x99, 0x37, 0x400, 0x1000)],
}


def th08_entries(raw):
    assert raw[:4] == b'PBGZ', raw[:4]
    count, offset, size = struct.unpack('<III', th_decrypt(raw[4:16], 0x1b, 0x37, 12, 0x400))
    count, offset, size = count - 123456, offset - 345678, size - 567891
    table = unlzss(th_decrypt(raw[offset:], 0x3e, 0x9b, 0x80, 0x400), size)
    return _with_zsize(_plain_entries(table, count), offset)


def th08_read(raw, entry, game):
    name, off, size, zsize = entry
    data = unlzss(raw[off:off + zsize], size)
    kind = data[3]
    for t, key, step, block, limit in TH08_PARAMS[game]:
        if t == kind:
            return th_decrypt(data[4:], key, step, block, limit)
    raise ValueError('tipo %r' % chr(kind))


def th07_entries(raw):
    assert raw[:4] == b'PBG4', raw[:4]
    count, offset, size = struct.unpack('<III', raw[4:16])
    table = unlzss(raw[offset:], size)
    return _with_zsize(_plain_entries(table, count), offset)


def th07_read(raw, entry):
    name, off, size, zsize = entry
    return unlzss(raw[off:off + zsize], size)


def th06_entries(raw):
    """PBG3 (TH06): la lista va en bits, con numeros de largo variable."""
    assert raw[:4] == b'PBG3', raw[:4]
    bits = Bits(raw)
    bits.pos = 4

    def number():
        size = bits.read(2)
        return bits.read((size + 1) * 8)
    count, table = number(), number()
    bits.pos, bits.bit = table, 0
    entries = []
    for _ in range(count):
        _unknown1, _unknown2, _checksum, off, size = [number() for _ in range(5)]
        name = ''
        while True:
            c = bits.read(8)
            if not c:
                break
            name += chr(c)
        entries.append([name, off, size])
    return _with_zsize(entries, table)


def th06_read(raw, entry):
    name, off, size, zsize = entry
    return unlzss(raw[off:off + zsize], size)


def fmt_tracks(fmt):
    tracks = []
    for i in range(0, len(fmt) - 51, 52):
        name = fmt[i:i + 16].split(b'\0')[0].decode('ascii', 'replace')
        if not name:
            break
        off, _chk, intro, total = struct.unpack_from('<IIII', fmt, i + 16)
        rate = struct.unpack_from('<I', fmt, i + 36)[0]
        tracks.append((name, off, intro, total, rate))
    return tracks
