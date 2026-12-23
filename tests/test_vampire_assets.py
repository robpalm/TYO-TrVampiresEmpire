import importlib.util
import pathlib
import unittest

ROOT=pathlib.Path(__file__).resolve().parents[1]
spec=importlib.util.spec_from_file_location("sabb",ROOT/"tools/decode-sabb.py")
decoder=importlib.util.module_from_spec(spec)
spec.loader.exec_module(decoder)

class VampireTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.payload=decoder.decode((ROOT/"original/TYO-TrVampiresEmpire").read_bytes())

    def test_exact_original(self):
        self.assertEqual(len(self.payload),241664)
        for name,start,end in (("logo-planes.bin",0x60000,0x64000),("scroll-font-planes.bin",0x6a000,0x6d480),("tyo-sprite-records.bin",0x79000,0x79240)):
            self.assertEqual((ROOT/"assets/display"/name).read_bytes(),self.payload[start-0x3f000:end-0x3f000])
        self.assertIn(b"INTRO CODED BY   FENZIE", self.payload[0x19000:0x19300])
        self.assertIn(b"19.03 -88", self.payload[0x19000:0x19300])

    def test_audio(self):
        score=(ROOT/"assets/audio/ms3-score.bin").read_bytes()
        samples=(ROOT/"assets/audio/ms3-samples.s8").read_bytes()
        self.assertEqual(score,self.payload[:9816])
        self.assertEqual(samples,self.payload[0x3000:0x1280c])
        self.assertEqual(len(samples),63500)
        self.assertEqual(score[470],24)
        self.assertEqual(max(score[472:496]),8)
        self.assertEqual((ROOT/"assets/preview/ms3.mod").read_bytes(),score+samples)

    def test_original_speed_commands(self):
        text=self.payload[0x19000:].split(b"\xff",1)[0]
        widths=self.payload[0x5d6b0-0x3f000:0x5d6ec-0x3f000]
        speed=3
        transitions=[]
        frame=index=tick=0
        width=8
        while index<len(text):
            frame+=1
            inserted=False
            n=speed
            for _ in range(n):
                tick+=1
                if inserted or tick!=width:
                    continue
                tick=0
                while index<len(text):
                    c=text[index]
                    index+=1
                    if c==60:
                        speed=min(13,speed+1);transitions.append((frame,speed));continue
                    if c==62:
                        speed=max(1,speed-1);transitions.append((frame,speed));continue
                    if 97<=c<=101:
                        continue
                    width=widths[c-32]
                    break
                inserted=True
        self.assertEqual(transitions,[(3,4),(3,5),(420,4),(872,5),(872,6),(1088,5),(1787,4),(1787,3),(2306,4),(2306,5),(2537,6),(3033,7),(3080,6),(3080,5),(3080,4),(3080,3)])
        self.assertEqual(frame,3212)

    def test_editable_scrolltext(self):
        text=(ROOT/"assets/scrolltext.txt").read_bytes()
        self.assertTrue(any(32<=c<=91 and c not in (60,62) for c in text))
        self.assertTrue(all(32<=c<=91 or 97<=c<=101 for c in text))

    def test_grid_bounds(self):
        # 32x28 glyphs, 50-byte row stride; each stays within its DMA plane.
        self.assertLessEqual(46+27*50+4,0x600)
        # 25 words x30 rows: two-byte guard ahead of base and 1500 bytes.
        self.assertLessEqual(25*2*30,0x600)
        self.assertLessEqual(176+190*12+68+29*12+8,3072)

if __name__=="__main__":
    unittest.main()
