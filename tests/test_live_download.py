"""The release helper must never publish a partial ISO or replace a local image."""
import hashlib
import importlib.util
import io
import tempfile
import unittest
from pathlib import Path

SCRIPT = Path(__file__).resolve().parents[1] / 'scripts' / 'get-live.py'
spec = importlib.util.spec_from_file_location('download', SCRIPT)
assert spec is not None and spec.loader is not None
download = importlib.util.module_from_spec(spec)
spec.loader.exec_module(download)


class Download(unittest.TestCase):
    def test_order_corruption_and_existing_file(self):
        with tempfile.TemporaryDirectory() as directory:
            out = Path(directory) / 'live.iso'
            chunks = [b'first', b'second']
            digest = hashlib.sha256(b''.join(chunks)).hexdigest()
            with self.assertRaises(ValueError):
                download.assemble(out, [io.BytesIO(x) for x in reversed(chunks)], digest)
            self.assertFalse(out.exists())
            download.assemble(out, [io.BytesIO(x) for x in chunks], digest)
            with self.assertRaises(FileExistsError):
                download.assemble(out, [], hashlib.sha256(b'').hexdigest())
            self.assertEqual(out.read_bytes(), b'firstsecond')
            self.assertEqual(list(out.parent.iterdir()), [out])
