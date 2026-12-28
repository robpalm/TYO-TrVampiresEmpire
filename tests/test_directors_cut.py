import importlib.util
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
spec=importlib.util.spec_from_file_location("motion",ROOT/"tools/generate-directors-motion.py")
m=importlib.util.module_from_spec(spec)
spec.loader.exec_module(m)

class DirectorsCutTests(unittest.TestCase):
    def test_exact_generated_table(self):
        self.assertEqual((ROOT/"src/director-motion.i").read_text(),m.assembly())

    def test_slower_original_trajectories(self):
        original=m.historical()
        director=m.director()
        self.assertEqual(tuple(map(len,original)),(60,72))
        self.assertEqual(tuple(map(len,director)),(90,108))
        for before,after in zip(original,director):
            for i in range(0,len(after),3):
                self.assertEqual(after[i],before[2*i//3])
            for i in range(8):
                low,high=min(row[i] for row in before),max(row[i] for row in before)
                self.assertGreaterEqual(min(row[i] for row in after),low)
                self.assertLessEqual(max(row[i] for row in after),high)
            self.assertLess(max(abs(a-b) for i in range(len(after)) for a,b in zip(after[i],after[(i+1)%len(after)])),8)
        self.assertLess(max(v+16 for row in director[0] for v in row),256)
        self.assertTrue(any(v&1 for row in director[1] for v in row))

    def test_sprite_outline_matches_scrolltext_blue(self):
        source=(ROOT/"src/display.s").read_text()
        self.assertIn("dc.w $0184,$000f,$0186,$000f",source)
        for reg in ("01a4","01ac","01b4","01bc"):
            self.assertIn(f"dc.w ${reg},$000f",source)
        for reg in ("01a2","01a6","01aa","01ae","01b2","01b6","01ba","01be"):
            self.assertIn(f"dc.w ${reg},$0fff",source)

    def test_wave_interpolation_stays_in_hardware_range(self):
        for a in range(16):
            for b in range(16):
                q=(a+b+1)//2
                self.assertTrue(min(a,b)<=q<=max(a,b))
                self.assertEqual((q*17)>>4,(q*17)&15)

    def test_scroll_glyph_tracking(self):
        import re
        source=(ROOT/"src/display.s").read_text()
        self.assertIn("addq.b #1,ScrollWidth",source)
        widths=[int(x,16) for x in re.findall(r"\$([0-9a-fA-F]+)",source.split("GlyphWidths:")[1].split("WaveA:")[0])]
        font=(ROOT/"assets/display/scroll-font-planes.bin").read_bytes()
        used=set((ROOT/"assets/scrolltext.txt").read_bytes())
        for c in sorted(used):
            if not 32<=c<=91 or c in (60,62):
                continue
            i=c-32
            off=(i//10)*1120+(i%10)*4
            occupied=0
            for row in range(28):
                p=off+row*40
                occupied |= int.from_bytes(font[p:p+4],"big")
                occupied |= int.from_bytes(font[p+0x1a40:p+0x1a44],"big")
            if occupied:
                rightmost=31-(occupied & -occupied).bit_length()+1
                self.assertGreaterEqual(widths[i]+1-1-rightmost,2,chr(c))
            self.assertLessEqual(widths[i]+1,32,chr(c))

    def test_one_pixel_slower_scroll_with_original_commands(self):
        import re
        source=(ROOT/"src/display.s").read_text()
        widths=[int(x,16) for x in re.findall(r"\$([0-9a-fA-F]+)",source.split("GlyphWidths:")[1].split("WaveA:")[0])]
        text=(ROOT/"assets/scrolltext.txt").read_bytes()
        speed=3
        frame=index=tick=0
        width=8
        effective=set()
        commands=[]
        while index<len(text):
            frame+=1
            inserted=False
            n=max(1,speed-1)
            effective.add(n)
            for _ in range(n):
                tick+=1
                if inserted or tick!=width:
                    continue
                tick=0
                while index<len(text):
                    c=text[index]
                    index+=1
                    if c==60:
                        speed=min(13,speed+1); commands.append(speed); continue
                    if c==62:
                        speed=max(1,speed-1); commands.append(speed); continue
                    if 97<=c<=101:
                        continue
                    width=widths[c-32]+1
                    break
                inserted=True
        self.assertEqual(effective,{2,3,4,5,6})
        self.assertEqual(commands,[4,5,4,5,6,5,4,3,4,5,6,7,6,5,4,3])
        self.assertEqual(frame,4336)
