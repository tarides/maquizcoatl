#!/usr/bin/env python3
"""Unit tests of the dump parser and translator (plan step 3).

  DUMPC=<path to driver/dumpc built on onig-dump> python3 -I test_classify.py

Compiled patterns: one per opcode of experiment #9's subset that
Oniguruma emits, one per push variant, a newline-bearing literal, a
str_n longer than 5 bytes, a literal holding an entry prefix and a named
group (raw name table before the list). Synthetic dumps: OP_FAIL (never
emitted for the fragment, FRAGMENT.md section 2), an ambiguous dump, a
fake header inside raw text, and a dump without a list.
"""
import os
import subprocess
import sys
import tempfile
import unittest

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import classify as c  # noqa: E402

CASES = [  # pattern, strict instructions or None, translated instructions
    (b"a", [("IStr", b"a"), ("IEnd",)]),
    (b"ab", [("IStr", b"ab"), ("IEnd",)]),
    (b"abc", [("IStr", b"abc"), ("IEnd",)]),
    (b"abcd", [("IStr", b"abcd"), ("IEnd",)]),
    (b"abcde", [("IStr", b"abcde"), ("IEnd",)]),
    (b"abcdefgh", [("IStr", b"abcdefgh"), ("IEnd",)]),
    (b"a\nb", [("IStr", b"a\nb"), ("IEnd",)]),
    (b"x\n   1: y", [("IStr", b"x\n   1: y"), ("IEnd",)]),
    (b"a|b", [("IPush", 3), ("IStr", b"a"), ("IJump", 4), ("IStr", b"b"), ("IEnd",)]),
    (b"(?<n>x)y", [("IMemStart", 1), ("IStr", b"x"), ("IMemEnd", 1), ("IStr", b"y"), ("IEnd",)]),
    (b"(a)|b", [("IPush", 5), ("IMemStartPush", 1), ("IStr", b"a"), ("IMemEnd", 1),
                ("IJump", 6), ("IStr", b"b"), ("IEnd",)]),
    (b"(?:a|)*", [("IPush", 7), ("IEmptyStart", 0), ("IPush", 5), ("IStr", b"a"),
                  ("IJump", 5), ("IEmptyEnd", 0), ("IJump", 0), ("IEnd",)]),
]
TRANSLATED = [  # pattern, strict offending opcode, translated instructions
    (b"(?:ab)*a", "push-or-jump-e1",
     [("IPush", 3), ("IStr", b"ab"), ("IJump", 0), ("IStr", b"a"), ("IEnd",)]),
    (b"(a|b)*c", "push-if-peek-next",
     [("IPush", 8), ("IMemStartPush", 1), ("IPush", 5), ("IStr", b"a"), ("IJump", 6),
      ("IStr", b"b"), ("IMemEnd", 1), ("IJump", 0), ("IStr", b"c"), ("IEnd",)]),
]
OUT = [(b"(?:ab)*c", "pop"), (b"^a", "begin-line"), (b"\\w", "word")]

HDR = b"push_mem_start: 0x0, push_mem_end: 0x0\ncode-length: %d\n"


def dumps(patterns):
    exe = os.environ.get("DUMPC")
    if not exe:
        raise unittest.SkipTest("DUMPC not set")
    with tempfile.TemporaryDirectory() as d:
        with open(os.path.join(d, "t.work"), "w") as f:
            for i, p in enumerate(patterns):
                f.write(f"P {i} 0 0 10000000 0 {p.hex()}\n")
        subprocess.run([exe, os.path.join(d, "t.work"), d], check=True)
        out = []
        for i in range(len(patterns)):
            with open(os.path.join(d, f"{i}.dump"), "rb") as f:
                out.append(f.read())
        return out


class Compiled(unittest.TestCase):
    def test_subset(self):
        for (p, want), data in zip(CASES, dumps([p for p, _ in CASES])):
            with self.subTest(p=p):
                e = c.parse_dump(data)
                self.assertEqual(c.translate(e, "strict"), (want, None))
                self.assertEqual(c.translate(e, "translated"), (want, None))

    def test_push_variants(self):
        for (p, off, want), data in zip(TRANSLATED, dumps([p for p, _, _ in TRANSLATED])):
            with self.subTest(p=p):
                e = c.parse_dump(data)
                self.assertEqual(c.translate(e, "strict"), (None, off))
                self.assertEqual(c.translate(e, "translated"), (want, None))

    def test_out(self):
        for (p, off), data in zip(OUT, dumps([p for p, _ in OUT])):
            with self.subTest(p=p):
                e = c.parse_dump(data)
                self.assertEqual(c.translate(e, "strict")[1], off)
                self.assertEqual(c.translate(e, "translated")[1], off)


class Synthetic(unittest.TestCase):
    def test_fail(self):
        data = b"\nPATTERN: /x/\n" + HDR % 2 + b"   0: fail  \n   1: end  \n\n"
        self.assertEqual(c.translate(c.parse_dump(data), "strict"), ([("IFail",), ("IEnd",)], None))

    def test_ambiguous(self):
        # entry 0's literal ends either before or after "\n   1: str_n  b"
        data = HDR % 3 + b"   0: str_n  a\n   1: str_n  b\n   1: str_n  c\n   2: end  \n\n"
        with self.assertRaises(c.Ambiguous):
            c.parse_dump(data)

    def test_fake_header_in_raw_text(self):
        fake = b"\nPATTERN: /x\n" + HDR % 1 + b"   0: end  \n/\n"
        real = HDR % 2 + b"   0: str_1  x\n   1: end  \n\n"
        self.assertEqual(c.parse_dump(fake + real), [("str_1", b"x"), ("end", b"")])

    def test_no_list(self):
        with self.assertRaises(c.NoList):
            c.parse_dump(b"\nPATTERN: /(/\nOPTIONS:\n")

    def test_encode(self):
        got = c.encode(7, [("IStr", b"ab"), ("IPush", 3), ("IStr", b"c"), ("IEnd",)], 0)
        self.assertEqual(got, "K 7 4 0\nO 0 0 2\nO 1 3 0\nO 0 2 1\nO 9 0 0\nT 616263\n")


if __name__ == "__main__":
    unittest.main(verbosity=2)
