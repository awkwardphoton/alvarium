#!/usr/bin/env python3
"""Writes a small PDF picture book with real text, for the book reader's
tests: two pages, eleven words on the first and two on the second.

    make_test_book.py OUTPUT.pdf
"""
import sys

PAGES = [['That night at home, Vivi watched.', 'Bubbles swimming around the tank.'], ['The End']]


def pdf(pages):
    objects = [b'<< /Type /Catalog /Pages 2 0 R >>', None, b'<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>']
    kids = []
    for lines in pages:
        stream = 'BT /F1 28 Tf 60 400 Td 36 TL ' + ' '.join('(%s) Tj T*' % line for line in lines) + ' ET'
        objects.append(b'<< /Length %d >>\nstream\n%s\nendstream' % (len(stream), stream.encode()))
        objects.append(b'<< /Type /Page /Parent 2 0 R /MediaBox [0 0 800 500] /Contents %d 0 R '
                       b'/Resources << /Font << /F1 3 0 R >> >> >>' % len(objects))
        kids.append(len(objects))
    objects[1] = b'<< /Type /Pages /Kids [%s] /Count %d >>' % (' '.join('%d 0 R' % kid for kid in kids).encode(), len(kids))
    output = b'%PDF-1.4\n'
    offsets = []
    for number, body in enumerate(objects, 1):
        offsets.append(len(output))
        output += b'%d 0 obj\n' % number + body + b'\nendobj\n'
    table = len(output)
    output += b'xref\n0 %d\n0000000000 65535 f \n' % (len(objects) + 1)
    output += b''.join(b'%010d 00000 n \n' % offset for offset in offsets)
    output += b'trailer\n<< /Size %d /Root 1 0 R >>\nstartxref\n%d\n%%%%EOF\n' % (len(objects) + 1, table)
    return output


if __name__ == '__main__':
    with open(sys.argv[1], 'wb') as handle:
        handle.write(pdf(PAGES))
