import ctypes as C
import importlib.machinery
import importlib.util
from pathlib import Path
import tempfile
import unittest
from PIL import Image

loader = importlib.machinery.SourceFileLoader('alvarium_cursor_build', str(Path(__file__).resolve().parents[1] / 'build-cursor-theme'))
spec = importlib.util.spec_from_loader(loader.name, loader)
module = importlib.util.module_from_spec(spec)
loader.exec_module(module)

class CursorThemeTests(unittest.TestCase):
    def test_scaled_hotspots(self):
        self.assertEqual(module.hotspot_at([4,4],48),(8,8))
        self.assertEqual(module.hotspot_at([9.5,3],48),(19,6))
        self.assertEqual(module.hotspot_at([12,12],16),(8,8))

    def test_libxcursor_round_trip_and_alpha(self):
        lib=module.xcursor_library()
        with tempfile.TemporaryDirectory() as directory:
            target=Path(directory)/'cursor'
            bitmap=Image.new('RGBA',(24,24),(200,100,50,128))
            module.compile_cursor(lib,target,[(24,bitmap,(4,4),0)])
            module.validate_cursor(lib,target,[24],[4,4])
            images=lib.XcursorFilenameLoadAllImages(str(target).encode())
            try:
                image=images.contents.images[0].contents
                self.assertEqual(image.pixels[0],0x80643219)
            finally:
                lib.XcursorImagesDestroy(images)

if __name__=='__main__': unittest.main()
