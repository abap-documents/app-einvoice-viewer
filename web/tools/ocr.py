"""Offline OCR for trusted Studio summary scans. Requires Poppler and Tesseract."""
import argparse,re,subprocess,tempfile
from pathlib import Path
def rows(text):
    for line in text.splitlines():
        m=re.fullmatch(r'\s*([\w.-]+)\s+.+?\s+[xX×]\s+([\d.,]+)\s+(-?\d+[.,]\d{2})\s+[A-Z]{3}\s*',line)
        if m:yield ';'.join(m.groups())
def extract(source):
    if source.stat().st_size>10000000:raise ValueError('10 MB limit')
    source=source.resolve()
    with tempfile.TemporaryDirectory() as temp:
        dest=Path(temp)/'page'
        info=subprocess.check_output(['pdfinfo',source],text=True,timeout=20)
        count=int(re.search(r'^Pages:\s+(\d+)',info,re.M)[1])
        if count>30:raise ValueError('30 page limit')
        for i in range(1,count+1):
            subprocess.run(['pdftoppm','-png','-scale-to','2600','-f',str(i),'-l',str(i),'-singlefile',source,dest],check=True,timeout=45)
            text=subprocess.check_output(['tesseract',dest.with_suffix('.png'),'stdout','--psm','6'],text=True,timeout=45)
            for record in rows(text):print(record)
if __name__=='__main__':
    cli=argparse.ArgumentParser(description=__doc__)
    cli.add_argument('source',type=Path)
    extract(cli.parse_args().source)
