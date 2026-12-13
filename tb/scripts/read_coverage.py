"""Doc va tong hop bao cao FUNCTIONAL COVERAGE cua hms_timer.

Nguon doc duoc:
  * file bao cao do TB ghi:   verify/testbench/sim/cov/func_cov_*.txt   (dong "<GROUP> <BIN> <HITS>")
  * hoac log Xcelium:         verify/testbench/sim/logs/xcelium/run_*/11_Wave.log (dong "COVER <GROUP> <BIN> hits=<N>")
Nhieu file -> GOP (cong so lan trung cua cung mot bin) -> coverage tong.

Cach dung (tu thu muc code/):
  python -I verify/testbench/scripts/read_coverage.py verify/testbench/sim/cov/func_cov_tb_hms_wave.txt
  python -I verify/testbench/scripts/read_coverage.py verify/testbench/sim/logs/xcelium/run_<ngay>_<pid>/11_Wave.log
  python -I verify/testbench/scripts/read_coverage.py --at-least 2 verify/testbench/sim/cov/func_cov_tb_hms_wave.txt
  python -I verify/testbench/scripts/read_coverage.py --target 95 a.txt b.txt      (gop 2 lan chay)

Tuy chon:
  --at-least N   bin chi tinh "da phu" khi trung >= N lan (mac dinh 1)
  --target P     muc tieu % tong; thap hon -> exit code 1 (dung cho regression)
  --all          in ca bang tung bin (mac dinh chi in bin trong / yeu)
"""
import argparse
import re
import sys
from collections import OrderedDict

RE_REPORT = re.compile(r'^(\S+)\s+(.+?)\s+(\d+)(?:\s+<-- HOLE)?\s*$')
RE_LOG = re.compile(r'^COVER\s+(\S+)\s+(.+?)\s+hits=(\d+)')
SKIP = ('FUNCTIONAL', 'GROUP', 'TOTAL')


def read_lines(path):
    return open(path, encoding='utf-8-sig', errors='replace').read().splitlines()


def parse(path):
    """Tra ve OrderedDict {(group, bin): hits}."""
    bins = OrderedDict()
    lines = [l.rstrip() for l in read_lines(path)]
    is_log = any(RE_LOG.match(l) for l in lines)       # log mo phong: chi tin dong "COVER ... hits="
    for line in lines:
        if is_log:
            m = RE_LOG.match(line)
        else:                                          # file bao cao: bo dong tieu de / tong
            if not line or line.split(' ', 1)[0] in SKIP:
                continue
            m = RE_REPORT.match(line)
        if m:
            key = (m.group(1), re.sub(r'\s+', ' ', m.group(2).strip()))   # gop khoang trang can le (Xcelium can phai ten)
            bins[key] = bins.get(key, 0) + int(m.group(3))
    return bins


def bar(pct, width=20):
    n = int(round(pct * width / 100.0))
    return '#' * n + '.' * (width - n)


def main():
    ap = argparse.ArgumentParser(description='Doc functional coverage hms_timer')
    ap.add_argument('files', nargs='+')
    ap.add_argument('--at-least', type=int, default=1)
    ap.add_argument('--target', type=float, default=100.0)
    ap.add_argument('--all', action='store_true')
    ap.add_argument('--curve', action='store_true',
                    help='in coverage GOP tich luy sau moi file (theo thu tu dua vao)')
    a = ap.parse_args()

    total = OrderedDict()
    curve = []
    for f in a.files:
        b = parse(f)
        if not b:
            print('CANH BAO: khong doc duoc bin nao trong %s' % f)
        for k, v in b.items():
            total[k] = total.get(k, 0) + v
        if total:
            nb = len(total)
            curve.append((f, 100.0 * sum(1 for h in total.values() if h >= 1) / nb,
                          100.0 * sum(1 for h in total.values() if h >= 2) / nb,
                          100.0 * sum(1 for h in total.values() if h >= a.at_least) / nb))
    if not total:
        print('Khong co du lieu coverage.')
        return 2

    if a.curve:
        print('DUONG CONG COVERAGE GOP (tich luy theo so file/seed):')
        print('  %4s  %-36s %8s %8s' % ('#', 'file', '>=1 lan', '>=2 lan'))
        for i, (f, c1, c2, _) in enumerate(curve, 1):
            print('  %4d  %-36s %7.1f%% %7.1f%%' % (i, f.replace('\\', '/').split('/')[-1], c1, c2))
        print()

    # tong hop theo nhom
    groups = OrderedDict()
    for (g, n), h in total.items():
        s = groups.setdefault(g, [0, 0])
        s[0] += 1
        s[1] += (h >= a.at_least)

    print('Nguon: %s' % (', '.join(a.files) if len(a.files) <= 3 else '%d file (gop)' % len(a.files)))
    print('Nguong "da phu": hits >= %d\n' % a.at_least)
    print('%-14s %7s %7s  %s' % ('NHOM', 'PHU', '%', ''))
    print('-' * 52)
    for g, (tot, cov) in groups.items():
        pct = 100.0 * cov / tot
        print('%-14s %3d/%-3d %6.1f%%  %s' % (g, cov, tot, pct, bar(pct)))
    n_tot = sum(v[0] for v in groups.values())
    n_cov = sum(v[1] for v in groups.values())
    pct_all = 100.0 * n_cov / n_tot
    print('-' * 52)
    print('%-14s %3d/%-3d %6.1f%%  %s' % ('TONG', n_cov, n_tot, pct_all, bar(pct_all)))

    holes = [(k, h) for k, h in total.items() if h < a.at_least]
    weak = [(k, h) for k, h in total.items() if a.at_least <= h <= a.at_least]
    print('\nBIN CHUA PHU (%d):' % len(holes))
    for (g, n), h in holes:
        print('   %-13s %-28s hits=%d' % (g, n, h))
    if not holes:
        print('   (khong co)')
    print('\nBIN VUA DU NGUONG - chi trung dung %d lan (%d) -> nen them kich ban:' % (a.at_least, len(weak)))
    for (g, n), h in weak:
        print('   %-13s %-28s hits=%d' % (g, n, h))

    if a.all:
        print('\nTAT CA BIN:')
        for (g, n), h in total.items():
            print('   %-13s %-28s %8d %s' % (g, n, h, '' if h >= a.at_least else '<-- HOLE'))

    ok = pct_all >= a.target
    print('\nKET LUAN: %.1f%% %s muc tieu %.1f%% -> %s' % (pct_all, '>=' if ok else '<', a.target, 'DAT' if ok else 'KHONG DAT'))
    return 0 if ok else 1


if __name__ == '__main__':
    sys.exit(main())
