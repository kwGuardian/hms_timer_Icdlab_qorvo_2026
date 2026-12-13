"""Cap nhat HMS_Timer_Test_Plan.xlsx theo Spec v6 (dung tren v5).

Chi dung thu vien chuan (zipfile + regex) de giu nguyen dinh dang workbook:
  * sua noi dung cac hang co san / them hang moi (copy style hang mau xen ke)
  * cap nhat ref cua table, conditionalFormatting, dataValidation, dimension
  * cap nhat cong thuc + gia tri cache cua sheet 00_Tong_quan
  * Trang thai (PASS/FAIL/CHUA CHAY) va so check LAY TU LOG mo phong.

Cach dung:  python -I update_test_plan.py <in.xlsx> <out.xlsx> <logs_dir> [<rand_dir>]
  <logs_dir> = thu muc run_* (bash verify/testbench/scripts/simulation.sh hoac simulation_questa.sh / iverilog)
  <rand_dir> = (tuy chon) thu muc rand_* ("simulation.sh random") -> hang SYS-23
  vd tu thu muc code/:
    python -I verify/testbench/scripts/update_test_plan.py \
        ../Doc/doc_code/doc_verification/HMS_Timer_Test_Plan_base_20261028.xlsx \
        ../Doc/doc_code/doc_verification/HMS_Timer_Test_Plan.xlsx \
        verify/testbench/sim/logs/xcelium/run_<ngay>_<pid> verify/testbench/sim/logs/xcelium/rand_<ngay>_<pid>
  Nhom nao khong co log trong thu muc do -> case tuong ung ghi "CHUA CHAY".
"""
import os
import re
import sys
import zipfile
from xml.sax.saxutils import escape

SRC, DST, LOGS = sys.argv[1], sys.argv[2], sys.argv[3]
RAND = sys.argv[4] if len(sys.argv) > 4 else None
# Cot ghi chu chi ghi ten file log + so check (khong ghi ngay chay, ten tool, duong dan thu muc).

# ---------------------------------------------------------------- log parsing
def read_lines(path):
    """Doc log mo phong (UTF-8)."""
    return open(path, encoding='utf-8-sig', errors='replace').read().splitlines()


ALL_LOGS = ['01_Clock_divider.log', '02_Button.log', '03_FSM.log', '04_Timeout.log', '05_Timer_counter.log',
            '06_Background.log', '07_System.log', '08_Button_top.log', '09_System_spec.log',
            '11_Wave.log']
MISSING_LOGS = [n[:-4] for n in ALL_LOGS if not os.path.exists(os.path.join(LOGS, n))]


def rand_stats():
    """Tong hop thu muc rand_* (nhieu seed): so seed PASS, so sanh, coverage gop."""
    if not RAND or not os.path.isdir(RAND):
        return None
    seeds = sorted(n for n in os.listdir(RAND) if re.match(r'seed_\d+\.log$', n))
    if not seeds:
        return None
    n_pass = n_cmp = n_mis = 0
    hits = {}
    for n in seeds:
        ok = False
        for line in read_lines(os.path.join(RAND, n)):
            m = re.match(r'SUMMARY checks=(\d+) errors=(\d+)', line)
            if m:
                ok = int(m.group(2)) == 0
            m = re.search(r'SCOREBOARD .*compares=(\d+) mismatches=(\d+)', line)
            if m:
                n_cmp += int(m.group(1)); n_mis += int(m.group(2))
            m = re.match(r'COVER\s+(\S+)\s+(.+?)\s+hits=(\d+)', line)
            if m:
                k = (m.group(1), re.sub(r'\s+', ' ', m.group(2).strip()))
                hits[k] = hits.get(k, 0) + int(m.group(3))
        n_pass += ok
    nb = len(hits) or 1
    cov = {t: sum(1 for v in hits.values() if v >= t) for t in (1, 2, 10)}
    return dict(seeds=len(seeds), n_pass=n_pass, n_cmp=n_cmp, n_mis=n_mis, nb=len(hits), cov=cov)


RSTAT = rand_stats()


def parse_log(name):
    path = os.path.join(LOGS, name)
    res = {}
    summary = None
    if not os.path.exists(path):
        return res, summary
    for line in read_lines(path):
        m = re.match(r'CASE_RESULT (\S+) (PASS|FAIL)\S*(?: checks=(\d+))?', line)
        if m:
            res[m.group(1)] = (m.group(2), int(m.group(3) or 0))
        m = re.search(r'SUMMARY:?\s+checks=(\d+)\s+errors=(\d+)', line)
        if m:
            summary = (int(m.group(1)), int(m.group(2)))
    return res, summary

LOG_OF_SHEET = {
    '01_Clock_divider': '01_Clock_divider.log',
    '02_Button': '02_Button.log',
    '03_FSM': '03_FSM.log',
    '04_Timeout': '04_Timeout.log',
    '05_Timer_counter': '05_Timer_counter.log',
    '06_Background': '06_Background.log',
    '07_System': '07_System.log',
}
LOG_OVERRIDE = {  # case -> log khac log mac dinh cua sheet
    'BTN-01': '08_Button_top.log', 'BTN-02': '08_Button_top.log', 'BTN-03': '08_Button_top.log',
    **{'SYS-%02d' % i: '09_System_spec.log' for i in range(11, 21)},
    'SYS-22': '11_Wave.log',
    'CLK-07': '09_System_spec.log',
}
LOG_CACHE = {}

def log_status(sheet, case_id):
    """Tra ve (status, note) cho mot case tu log."""
    if case_id == 'SYS-23':  # TB ngau nhien, nhieu seed
        if not RSTAT:
            return 'CHƯA CHẠY', 'Chưa có thư mục rand_* (bash verify/testbench/scripts/simulation.sh random)'
        r = RSTAT
        st = 'PASS' if r['n_pass'] == r['seeds'] and r['n_mis'] == 0 else 'FAIL'
        return st, 'Log: seed_*.log | %d/%d seed PASS | %d chu kỳ so sánh, %d sai lệch | coverage gộp >=1: %d/%d, >=2: %d/%d, >=10: %d/%d' % (
            r['n_pass'], r['seeds'], r['n_cmp'], r['n_mis'],
            r['cov'][1], r['nb'], r['cov'][2], r['nb'], r['cov'][10], r['nb'])
    if case_id == 'SYS-22':  # TB black-box + scoreboard + functional coverage
        path = os.path.join(LOGS, '11_Wave.log')
        if not os.path.exists(path):
            return 'CHƯA CHẠY', 'Chưa có log 11_Wave.log'
        summ = parse_log('11_Wave.log')[1]
        cov = mis = ''
        for line in read_lines(path):
            m = re.match(r'COVER total=(\d+) covered=(\d+) holes=(\d+)', line)
            if m:
                cov = '%s/%s bin' % (m.group(2), m.group(1))
            m = re.search(r'SCOREBOARD compares=(\d+) mismatches=(\d+)', line)
            if m:
                mis = '%s chu kỳ so sánh, %s sai lệch' % (m.group(1), m.group(2))
        st = 'PASS' if summ and summ[1] == 0 else 'FAIL'
        return st, 'Log: 11_Wave.log | checks=%d errors=%d | %s | coverage %s' % (summ[0], summ[1], mis, cov)
    log = LOG_OVERRIDE.get(case_id, LOG_OF_SHEET[sheet])
    if log not in LOG_CACHE:
        LOG_CACHE[log] = parse_log(log)
    res, summ = LOG_CACHE[log]
    lookup = case_id
    if case_id == 'CLK-07':
        lookup = 'SYS-20'
    # CLK-01..05: TB chi in tong ket toan khoi; CLK-06 co dong CASE_RESULT rieng
    if case_id in ('CLK-01', 'CLK-02', 'CLK-03', 'CLK-04', 'CLK-05'):
        if not summ:
            return 'CHƯA CHẠY', 'Chưa có log'
        return ('PASS' if summ[1] == 0 else 'FAIL'), 'Log: %s | toàn khối: %d checks / %d errors' % (log, summ[0], summ[1])
    if lookup not in res:
        return 'CHƯA CHẠY', 'Không thấy %s trong %s' % (lookup, log)
    st, n = res[lookup]
    return st, 'Log: %s | %s checks=%d' % (log, lookup, n)

# ---------------------------------------------------------------- xlsx helpers
z = zipfile.ZipFile(SRC)
files = {n: z.read(n) for n in z.namelist()}
z.close()

def txt(name):
    return files[name].decode('utf8')

wb = txt('xl/workbook.xml')
rels = txt('xl/_rels/workbook.xml.rels')
sheet_file = {}
for m in re.finditer(r'<sheet [^>]*name="([^"]+)"[^>]*r:id="([^"]+)"', wb):
    tgt = re.search(r'Id="%s"[^>]*Target="([^"]+)"' % m.group(2), rels) or \
          re.search(r'Target="([^"]+)"[^>]*Id="%s"' % m.group(2), rels)
    sheet_file[m.group(1)] = 'xl/' + tgt.group(1).lstrip('/').replace('xl/', '')

ss_xml = txt('xl/sharedStrings.xml')
ss_items = re.findall(r'<si>.*?</si>', ss_xml, flags=re.S)
ss_index = {}

def sidx(text):
    if text in ss_index:
        return ss_index[text]
    ss_items.append('<si><t xml:space="preserve">%s</t></si>' % escape(text))
    ss_index[text] = len(ss_items) - 1
    return ss_index[text]

def col_row(ref):
    m = re.match(r'([A-Z]+)(\d+)', ref)
    return m.group(1), int(m.group(2))

def set_cell(xml, ref, text):
    pat = re.compile(r'<c r="%s"((?: [^>]*?)?)(?:/>|>.*?</c>)' % ref, re.S)
    m = pat.search(xml)
    if not m:
        raise KeyError(ref)
    attrs = re.sub(r'\s+t="[^"]*"', '', m.group(1))
    new = '<c r="%s"%s t="s"><v>%d</v></c>' % (ref, attrs, sidx(text))
    return xml[:m.start()] + new + xml[m.end():]

def get_row(xml, r):
    m = re.search(r'<row r="%d"[ >].*?</row>' % r, xml, re.S)
    return m.group(0) if m else None

def row_ids(xml, first):
    """Lay ID cot A cua cac hang du lieu."""
    ids = {}
    r = first
    while True:
        row = get_row(xml, r)
        if row is None:
            break
        m = re.search(r'<c r="A%d"[^>]*t="s"[^>]*><v>(\d+)</v>' % r, row)
        if m:
            raw = re.sub(r'<[^>]+>', '', ss_items[int(m.group(1))])
            ids[raw] = r
        r += 1
    return ids, r - 1

COLS = 'ABCDEFGHIJ'

def append_row(xml, first_data, last, values):
    """Them hang moi sau `last`, style copy tu hang mau cung chan/le."""
    new_r = last + 1
    tpl_r = first_data + ((new_r - first_data) % 2)
    tpl = get_row(xml, tpl_r)
    row = re.sub(r'<row r="%d"' % tpl_r, '<row r="%d"' % new_r, tpl, count=1)
    row = re.sub(r'r="([A-Z]+)%d"' % tpl_r, lambda m: 'r="%s%d"' % (m.group(1), new_r), row)
    for i, v in enumerate(values):
        row = set_cell(row, '%s%d' % (COLS[i], new_r), v)
    pos = xml.index('</sheetData>')
    return xml[:pos] + row + xml[pos:], new_r

def fix_ranges(xml, first_data, last, sheet_path):
    xml = re.sub(r'<dimension ref="A1:([A-Z]+)\d+"/>', lambda m: '<dimension ref="A1:%s%d"/>' % (m.group(1), last), xml)
    xml = re.sub(r'(<conditionalFormatting sqref="I%d:I)\d+' % first_data, r'\g<1>%d' % last, xml)
    xml = re.sub(r'(<dataValidation [^>]*sqref="I%d:I)\d+' % first_data, r'\g<1>%d' % last, xml)
    # table cua sheet
    rel_name = sheet_path.replace('worksheets/', 'worksheets/_rels/') + '.rels'
    if rel_name in files:
        t = re.search(r'Target="\.\./tables/([^"]+)"', txt(rel_name)).group(1)
        tn = 'xl/tables/' + t
        tx = txt(tn)
        tx = re.sub(r'ref="([A-Z]+\d+):([A-Z]+)\d+"', lambda m: 'ref="%s:%s%d"' % (m.group(1), m.group(2), last), tx, count=1)
        files[tn] = tx.encode('utf8')
    return xml

# ---------------------------------------------------------------- noi dung
def L(sheet, cid, extra=''):
    st, note = log_status(sheet, cid)
    return st, ('%s | %s' % (extra, note)).lstrip(' |')

# Ghi chu cu (ban 28/10) da loi thoi -> thay bang noi dung moi; cac ghi chu cu khac giu phan nhan xet,
# bo phan "Log: <file cu> | checks=..." .
OLD_NOTE_OVERRIDE = {
    'CLK-02': 'TB dùng tham số thu nhỏ P_DIV_1KHZ=4; cấu hình thật 1000×1000 kiểm ở CLK-06.',
    'CLK-03': 'TB dùng tham số thu nhỏ P_DIV_1KHZ=4, P_DIV_1HZ=3; cấu hình thật 1000×1000 kiểm ở CLK-06.',
    'CLK-04': 'Kiểm độ rộng bộ đếm với divisor 4/3; cấu hình thật 1000×1000 kiểm ở CLK-06.',
}

def old_remark(cid, old):
    if cid in OLD_NOTE_OVERRIDE:
        return OLD_NOTE_OVERRIDE[cid]
    keep = [p.strip() for p in old.split('|')
            if p.strip() and not re.match(r'(Log:|toàn khối:|checks=)', p.strip())]
    return ' '.join(keep)

# Cap nhat noi dung cac hang co san: {sheet: {ID: {col: text}}}
EDIT = {
    '02_Button': {
        'DC-04': {
            'F': 'Lần nhấn thứ hai trùng chu kỳ hết hạn (tick_1khz & count = P-1): theo Bảng 22 (spec v6, mục 2.3.5), hết hạn được ưu tiên.',
            'G': 'sel_double_tick=0; count=0; value_flag=0 (không mở cửa sổ mới). Chu kỳ sau sel_double_tick=0.',
            'H': 'Biên hết hạn: sel_double_tick=0; count=0; value_flag=0.',
            'J*': 'Sửa expected: bản cũ ghi =1 theo RTL cũ, trái Bảng 22 spec v6 (hết hạn ưu tiên). RTL double_click đã sửa (~expire). Ở TOP không xảy ra được vì sel_tick luôn lệch pha +2 clk so với tick_1khz (mục 2.8).',
        },
        'BTN-02': {
            'E': 'Nhấn SEL đủ ngưỡng; nhả ngắn (< 10 ms, 2 tick) rồi giữ lại đủ ngưỡng; sau đó nhả hợp lệ đủ ngưỡng rồi nhấn lại lần 2.',
            'F': 'Bảng 17, 19, 21 (spec v6): nhả quá ngắn chưa được debounce xác nhận nên không tạo sườn nhấn mới hay nhấn đúp; sau lần nhả/nhấn hợp lệ tiếp theo trong cửa sổ mới phát sel_double_tick.',
            'G': 'Sau giai đoạn nhả ngắn: sel_tick=1, sel_double_tick=0. Sau lần nhả/nhấn hợp lệ kế tiếp: sel_tick=2, sel_double_tick=1.',
            'H': 'Chưa nhả đủ lâu: sel_tick=1, sel_double_tick=0; sau một lần nhả/nhấn hợp lệ tiếp theo: sel_tick=2, sel_double_tick=1.',
            'J*': 'Đồng bộ mô tả kịch bản và expected với đủ hai pha kiểm tra liên tiếp trong tb_button_top (nhả thiếu -> nhả/nhấn hợp lệ).',
        },
        'BTN-03': {
            'D': 'Nhiều nút đồng thời & độc lập',
            'E': 'Nhấn UP và DOWN cùng lúc; giữ UP rồi nhả/nhấn lại DOWN; nhấn đồng thời cả 3 nút SEL+UP+DOWN 2 lần liên tiếp.',
            'F': 'Ba kênh xử lý độc lập và đối xứng chu kỳ (spec v6, mục 2.3): nhấn cùng chu kỳ phát tick đúng cùng chu kỳ clk; giữ một kênh không chặn kênh kia; nhấn đúp 3 nút cùng lúc phát đủ từng tick và sel_double_tick.',
            'G': 'UP+DOWN cùng lúc: up_tick=1, down_tick=1 tại đúng cùng chu kỳ clk (up_tick_time == down_tick_time). Giữ UP nhấn lại DOWN: (sel,up,down,double)=(0,1,2,0). Cả 3 nút nhấn 2 lần: (1,1,1,0) rồi (2,2,2,1).',
            'H': 'UP+DOWN trùng đúng chu kỳ clk (up_tick_time == down_tick_time); giữ UP nhấn lại DOWN -> (0,1,2,0); cả 3 nút 2 lần -> (1,1,1,0) rồi (2,2,2,1).',
            'J*': 'Sửa expected khớp spec v6 & tb_button_top: ba kênh đối xứng nên nhấn đồng thời bắt buộc phát xung cùng chu kỳ clk (TB kiểm cứng up_tick_time == down_tick_time), kèm tổ hợp 3 nút.',
        },
    },
    '04_Timeout': {
        'TO-01': {'E': 'Đang đếm ở chế độ chỉnh; đưa rst_n = 0.', 'F': 'Reset bất đồng bộ xóa bộ đếm và đầu ra (Bảng 24 spec v6).',
                  'G': 'count=0; timeout_5s=0 ngay khi rst_n=0.', 'H': 'count=0; timeout_5s=0 khi rst_n=0.'},
        'TO-02': {'E': 'current_state=NORMAL; cấp 12 xung tick_1hz.', 'F': 'Không theo dõi timeout ở NORMAL (spec v6, mục 2.4).',
                  'G': 'count=0; timeout_5s=0 tại mọi mốc.', 'H': '12/12 mốc: count=0; timeout_5s=0.',
                  'J*': 'Sửa nội dung: spec v6 (mục 1.6 & 2.4) chốt dùng tick_1hz (bản cũ ghi tick_1khz).'},
        'TO-03': {'E': 'Vào SET_HOUR, không thao tác; cấp tick_1hz liên tiếp.', 'F': 'Xung tick_1hz đầu tiên lập mốc, thêm 5 khoảng 1 s -> timeout tại xung thứ 6 (chờ 5-6 s, mục 2.4).',
                  'G': 'Tick 1..5: timeout_5s=0. Tick 6: timeout_5s=1.', 'H': 'Tick 1..5: timeout_5s=0; tick 6: timeout_5s=1.',
                  'J*': 'Sửa expected: bản cũ "tick thứ 5" chép theo RTL cũ (chờ 4-5 s), trái spec v6 mục 2.4 (mốc ở xung đầu, đủ 5 khoảng 1 s: xung thứ 6, 5-6 s). RTL đã sửa PL_TIMEOUT_COUNT=5.'},
        'TO-04': {'E': 'Đang đếm (4 tick) thì phát sel_tick.', 'F': 'SEL khởi động lại định thời (Bảng 24 spec v6).',
                  'G': 'count=0; timeout_5s=0; sau đó cần đủ 6 tick mới timeout.', 'H': 'count=0 sau SEL; tick 1..5 =0, tick 6 =1.'},
        'TO-05': {'E': 'Đang đếm thì lần lượt phát up_tick, down_tick.', 'F': 'UP/DOWN khởi động lại định thời (Bảng 24 spec v6).',
                  'G': 'Sau mỗi phím count=0; timeout chỉ sau đủ 6 tick tính từ phím cuối.', 'H': 'Sau UP và DOWN: count=0; tick 6 sau DOWN: timeout_5s=1.'},
        'TO-06': {'E': 'Phát SEL/UP/DOWN đúng chu kỳ có tick_1hz hết hạn (tick thứ 6).', 'F': 'Bảng 24 (spec v6, mục 2.4): thao tác trùng tick_1hz ưu tiên khởi động lại, không tính xung đó.',
                  'G': 'timeout_5s=0; count=0; timeout mới sau đủ 6 tick tiếp theo.', 'H': 'Cả 3 phím: timeout_5s=0, count=0; sau 6 tick tiếp: timeout_5s=1.',
                  'J*': 'Sửa expected: bản cũ "timeout thắng phím" trái Bảng 24 spec v6 ("thao tác trùng tick_1hz: ưu tiên khởi động lại"). RTL đã đổi ưu tiên counter_reset > expire. Ở TOP không xảy ra được (phím lệch pha +2 clk so với tick, mục 2.8).'},
        'TO-07': {'E': 'Kích hoạt timeout, tiếp tục cấp clk không có tick.', 'F': 'timeout_5s là đầu ra thanh ghi, xung rộng đúng 1 chu kỳ clk (mục 2.4).',
                  'G': 'timeout_5s=1 đúng 1 chu kỳ; các chu kỳ sau =0.', 'H': 'Chu kỳ sau xung: timeout_5s=0; 8 chu kỳ tiếp =0.',
                  'J*': 'Sửa expected: bản cũ chấp nhận timeout giữ mức tới tick kế tiếp (trái spec v6 "rộng một chu kỳ clk"). RTL đã sửa.'},
        'TO-08': {'E': 'Chế độ chỉnh, không phím, không tick_1hz; vẫn cấp clk.', 'F': 'Bộ đếm chỉ tăng khi có tick_1hz.',
                  'G': 'count giữ nguyên; timeout_5s=0.', 'H': 'count giữ 3; timeout_5s=0 trong 12 chu kỳ.',
                  'J*': 'Sửa nội dung: tick_1hz (bản cũ ghi tick_1khz).'},
    },
    '05_Timer_counter': {
        'EDT-07': {
            'D': 'Quay vòng & sát biên giờ',
            'E': 'SET_HOUR: UP tại 23, DOWN tại 0 (quay vòng); UP tại 22, DOWN tại 1 (sát biên).',
            'F': 'Mục 2.7.2 (spec v6): giờ tăng vòng 23 -> 0, giảm vòng 0 -> 23; tại sát biên 22 -> 23 và 1 -> 0 tăng/giảm bình thường, không quay vòng sớm; phút/giây giữ nguyên.',
            'G': 'UP: 23->0 và 22->23. DOWN: 0->23 và 1->0; set_min/set_sec giữ nguyên (34,56).',
            'H': 'UP 23->0: (0,34,56); DOWN 0->23: (23,34,56); UP 22->23: (23,34,56); DOWN 1->0: (0,34,56).',
            'J*': 'Bổ sung 2 check sát biên (22->23, 1->0) sau mutation test M9 để bắt lỗi ngưỡng quay vòng sai ngay ở unit TB.',
        },
        'EDT-08': {
            'D': 'Quay vòng & sát biên phút/giây',
            'E': 'SET_MIN & SET_SEC: UP tại 59, DOWN tại 0 (quay vòng); UP tại 58, DOWN tại 1 (sát biên).',
            'F': 'Mục 2.7.2 (spec v6): phút và giây tăng vòng 59 -> 0, giảm vòng 0 -> 59, không nhớ/mượn sang trường khác; sát biên 58 -> 59 và 1 -> 0 không quay vòng sớm.',
            'G': 'Phút & giây: UP 59->0 và 58->59; DOWN 0->59 và 1->0; các trường khác giữ nguyên.',
            'H': 'Phút & giây quay vòng 59<->0 và sát biên 58->59, 1->0 đúng cả 8 phép thử; trường khác giữ nguyên.',
            'J*': 'Bổ sung 4 check sát biên (phút/giây 58->59, 1->0) để phủ kín biên ngưỡng 59 ngay ở unit TB.',
        },
        'CTL-01': {'J*': 'Sửa TB: UP đưa vào sau chu kỳ capture (bản cũ đưa UP đúng chu kỳ capture).'},
        'CTL-03': {'J*': 'Sửa TB: thao tác chỉnh đưa vào sau chu kỳ capture (chu kỳ capture dành cho chụp giá trị).'},
        'CTL-04': {'J*': 'Sửa TB: UP+DOWN đưa vào sau chu kỳ capture.'},
        'CTL-05': {'J*': 'Sửa TB: thao tác chỉnh đưa vào sau chu kỳ capture.'},
        'CTL-06': {'J*': 'Sửa TB: UP đầu tiên đưa vào sau chu kỳ capture (để "sửa rồi hoàn tác" đúng nghĩa).'},
        'MUX-02': {'G': 'current_state=1/2/3: h_out=set_hour; m_out=set_min; s_out=set_sec (Bảng 33 spec v6, mục 2.7.4).'},
        'TMR-01': {
            'F': 'Sau cạnh capture khi vào chế độ chỉnh, set_hour/min/sec nhận đồng thời giá trị BG tại cạnh đó; từ chu kỳ sau cạnh capture, output hiển thị snapshot mới. Sau đó BG thay đổi không làm SET thay đổi nếu chưa có thao tác chỉnh.',
        },
    },
    '06_Background': {
        'BG-01': {'F': 'Reset bất đồng bộ đưa thời gian nền về 00:00:00 (Bảng 28 spec v6).'},
        'BG-03': {'F': '12:34:58 + 1 tick -> 12:34:59.'},
        'BG-04': {'F': '12:34:59 + 1 tick -> 12:35:00 (nhớ sang phút).'},
        'BG-05': {'F': '12:59:59 + 1 tick -> 13:00:00 (nhớ sang giờ).'},
        'BG-06': {'F': '23:59:59 + 1 tick -> 00:00:00 (quay vòng ngày).'},
    },
    '07_System': {
        'SYS-04': {
            'H': 'Không sửa, chờ hết hạn (tick thứ 6, 5-6 s): state=0, update_en pulses=0, OUT=(0,0,6).',
            'J*': 'Cập nhật giá trị quan sát OUT=(0,0,6) khớp timeout 6 tick (5-6 s) của spec v6.',
        },
    },
}

# Hang moi: {sheet: [(ID, B, C, D, E, F, G, H)]}  (I, J sinh tu log)
NEW = {
    '01_Clock_divider': [
        ('CLK-06', 'clock_divider', 'clock_divider', 'Cấu hình sản phẩm 1000×1000',
         'Instance thứ hai P_DIV_1KHZ=1000, P_DIV_1HZ=1000; reset rồi chạy 2 000 050 chu kỳ clk.',
         'Xác nhận độ rộng bộ đếm ($clog2) và tick 1 kHz/1 Hz ở cấu hình sản phẩm (các TB khác dùng tham số thu nhỏ).',
         'tick_1khz đúng mỗi 1000 clk; tick_1hz đúng mỗi 1 000 000 clk và trùng tick_1khz; mọi xung rộng 1 clk; bộ đếm đạt tối đa 999.',
         '__CLK06__'),
        ('CLK-07', 'clock_divider', 'clock_divider', 'Nạp thời gian không reset pha bộ chia',
         'Có update_en (nạp SET vào BG) nằm giữa hai tick_1hz.',
         'Bảng 6 (spec v6, mục 2.1): nạp thời gian mới giữ nguyên pha bộ chia.',
         'Mọi khoảng giữa hai tick_1hz = đúng 1 s, kể cả khoảng chứa update_en.',
         'Monitor A6: 0 vi phạm chu kỳ tick_1hz; có 1 update_en nằm trong khoảng đo.'),
    ],
    '02_Button': [
        ('SYN-04', 'Button conditioning unit', '2FF synchronizer', 'Giữ nút khi nhả reset',
         'Giữ *_in = 1 trong lúc rst_n = 0 rồi nhả reset.',
         'Bảng 8 & Bảng 11 (spec v6, mục 2.2 & 2.3.2): mức nhấn được truyền qua hai tầng FF sau khi nhả reset.',
         'Trong reset: FF1=FF2=0. Cạnh 1 sau nhả: FF1=1, *_sync=0. Cạnh 2: *_sync=1.',
         '3 kênh: trong reset FF1=0,*_sync=0; cạnh 1 FF1=1; cạnh 2 *_sync=1.'),
        ('DB-09', 'Button conditioning unit', 'Debounce filter', 'Trở về mức cũ đúng chu kỳ xác nhận',
         'count=10, đầu vào trở lại mức cũ đúng chu kỳ có tick_1khz.',
         'Bảng 17 (spec v6, mục 2.3.3): different=0 làm accept=0, không cập nhật đầu ra.',
         '*_db giữ nguyên (=0); count=0.',
         '3 kênh: *_db=0; count=0 sau chu kỳ đó.'),
        ('DB-10', 'Button conditioning unit', 'Debounce filter', 'Đang giữ nút khi nhả reset',
         '*_sync = 1 trong lúc reset, giữ tiếp sau khi nhả reset.',
         'Bảng 17 (spec v6, mục 2.3.3): mức nhấn phải được xác nhận đủ thời gian trước khi *_db lên 1.',
         'Tick 1..10: *_db=0. Tick 11: *_db=1.',
         '3 kênh: tick 1..10 *_db=0; tick 11 *_db=1.'),
        ('EDG-05', 'Button conditioning unit', 'Edge detector', 'Reset',
         'Reset bất đồng bộ đúng lúc *_tick = 1.',
         'Bảng 19 (spec v6, mục 2.3.4): reset xóa trạng thái lưu và xung sự kiện.',
         '*_tick=0; db_d=0 ngay khi rst_n=0; không phát xung sau khi nhả reset.',
         '3 kênh: tick=0, db_d=0 khi reset; 3 chu kỳ sau nhả reset tick=0.'),
        ('DC-07', 'Button conditioning unit', 'Double-click', 'Nhấn 3 lần',
         'Ba sel_tick liên tiếp trong NORMAL (khối đơn lẻ).',
         'Lần 2 phát double và kết thúc cửa sổ; lần 3 là lần đầu của cửa sổ mới.',
         'Lần 2: sel_double_tick=1. Lần 3: sel_double_tick=0; value_flag=1.',
         'Lần 2: double=1; lần 3: double=0, value_flag=1.'),
        ('DC-08', 'Button conditioning unit', 'Double-click', 'Lần 2 tại vị trí hợp lệ cuối',
         'count = P-1, sel_tick thứ hai đến giữa hai tick (chưa hết hạn).',
         'Biên trong cửa sổ: vẫn là nhấn đúp hợp lệ.',
         'sel_double_tick=1.',
         'count=299 trước nhấn; sel_double_tick=1.'),
        ('DC-09', 'Button conditioning unit', 'Double-click', 'Reset khi đang chờ lần 2',
         'Đã có lần nhấn đầu (value_flag=1), đưa rst_n=0.',
         'Rời NORMAL hoặc reset: xóa quá trình chờ nhấn đúp.',
         'value_flag=0; count=0; sel_double_tick=0. Lần nhấn sau reset là lần đầu.',
         'Reset: value_flag=0, count=0; nhấn sau reset: double=0, value_flag=1.'),
    ],
    '03_FSM': [
        ('FSM-10', 'fsm', 'fsm', 'Bỏ qua nhấn đúp khi đang chỉnh', 'Ở SET_HOUR/SET_MIN/SET_SEC; sel_double_tick = 1.',
         'sel_double_tick được bỏ qua khi đã ở chế độ cài đặt.', 'current_state giữ nguyên 1/2/3.',
         'Cả 3 trạng thái: current_state giữ nguyên.'),
        ('FSM-11', 'fsm', 'fsm', 'SEL và nhấn đúp cùng chu kỳ', 'NORMAL; sel_tick = sel_double_tick = 1.',
         'Trong NORMAL chỉ sel_double_tick được dùng; sel_tick đi kèm không làm chuyển thêm trạng thái.',
         'current_state=1 (SET_HOUR), không sang SET_MIN.', 'current_state=1.'),
    ],
    '04_Timeout': [
        ('TO-09', 'timeout_5s_counter', 'timeout_5s_counter', 'Không phát lặp trong cùng phiên',
         'Sau timeout, giữ chế độ chỉnh (mức khối), cấp thêm 12 tick; sau đó 1 phím UP.',
         'Bảng 24 (spec v6, mục 2.4): hết hạn phát một xung, không phát lặp cho cùng phiên (cờ fired).',
         '12 tick sau timeout: timeout_5s=0. Sau phím: timeout lại tại tick thứ 6.',
         '12/12 tick: timeout_5s=0; sau UP: tick 6 timeout_5s=1.'),
        ('TO-10', 'timeout_5s_counter', 'timeout_5s_counter', 'UP và DOWN cùng lúc',
         'Đang đếm thì up_tick = down_tick = 1.', 'Bảng 34 (spec v6, mục 2.4 & 2.8): UP đồng thời DOWN không chỉnh nhưng vẫn khởi động lại timeout.',
         'count=0; timeout sau đủ 6 tick mới.', 'count=0; tick 6 sau phím: timeout_5s=1.'),
        ('TO-11', 'timeout_5s_counter', 'timeout_5s_counter', 'Phím trùng tick thường',
         'Sau 3 tick, phát SEL cùng chu kỳ tick_1hz.', 'Bảng 24 (spec v6, mục 2.4): thao tác trùng tick_1hz ưu tiên khởi động lại, không tính xung đó.',
         'count=0 (không lên 4); timeout sau đủ 6 tick mới.', 'count=0; tick 6 sau phím: timeout_5s=1.'),
        ('TO-12', 'timeout_5s_counter', 'timeout_5s_counter', 'Về NORMAL giữa chừng',
         'Đang đếm (4 tick) thì current_state = NORMAL, sau đó vào lại.',
         'Bảng 24 (spec v6, mục 2.4): trở về NORMAL xóa quá trình đếm; vào cài đặt bắt đầu khoảng chờ mới.',
         'count=0 ở NORMAL; vào lại cần đủ 6 tick.', 'count=0; vào lại: tick 6 timeout_5s=1.'),
    ],
    '05_Timer_counter': [
        ('EDT-12', 'timer_counter', 'edit_value', 'SEL đồng thời UP/DOWN',
         'SET_HOUR: SEL+UP; SET_MIN: SEL+DOWN (cùng chu kỳ).',
         'Bảng 34 (spec v6, mục 2.7.3 & 2.8): SEL ưu tiên, chỉ chuyển trường hoặc kết thúc; không chỉnh.',
         'set_hour, set_min, set_sec giữ nguyên snapshot (12,34,56).',
         'SET giữ (12,34,56) sau SEL+UP và SEL+DOWN.'),
        ('CTL-07', 'timer_counter', 'controller', 'SEL đồng thời UP không đặt changed',
         'SET_HOUR: sel_tick = up_tick = 1; sau đó kết thúc ở SET_SEC.',
         'Mục 2.7.3 (spec v6): enable = edit_mode & ~sel_tick & (up_tick ^ down_tick) -> không ghi nhận thao tác chỉnh.',
         'enable=0; changed=0; update_en=0 khi finish.', 'enable=0; changed=0; update_en=0.'),
        ('CTL-08', 'timer_counter', 'controller', 'UP trong chu kỳ capture',
         'up_tick = 1 đúng chu kỳ NORMAL -> SET_HOUR (capture=1).',
         'Mục 2.7.2 & Bảng 32 (spec v6): capture (reset của edit_value) ưu tiên hơn chỉnh; enable của controller không xét capture nên đặt changed=1. Không xảy ra tại TOP vì phím lệch pha +2 clk với chu kỳ capture (mục 2.8).',
         'capture=1, enable=1; SET=BG (không chỉnh); changed=1; update_en=1 khi finish (nạp lại bản chụp).',
         'capture=1, enable=1; SET=(12,34,56); changed=1; update_en=1; BG=(12,34,56).'),
        ('CTL-09', 'timer_counter', 'controller', 'Bảng chân lý finish',
         'Duyệt 8 tổ hợp state_sec, timeout_5s, sel_tick (SET_HOUR/SET_SEC).',
         'Bảng 31 Finish_logic (spec v6, mục 2.7.3): finish = timeout_5s | (state_sec & sel_tick).',
         'finish đúng 8/8 hàng của Bảng 31 (Finish_logic).', 'finish đúng 8/8 tổ hợp.'),
        ('MUX-03', 'timer_counter', 'mux2_1', 'Nguồn chỉ phụ thuộc trạng thái',
         'SET_HOUR rồi đổi BG; NORMAL rồi đổi SET.',
         'Bảng 33 (spec v6, mục 2.7.4): NORMAL -> bg_*, SET_* -> set_*; mux2_1 không xét tín hiệu khác.',
         'SET_HOUR: OUT=SET (7,8,9) dù BG đổi. NORMAL: OUT=BG (1,2,3) dù SET đổi.',
         'SET_HOUR: OUT=(7,8,9); NORMAL: OUT=(1,2,3).'),
        ('TMR-03', 'timer_counter', 'Toàn khối timer', 'Hiển thị chu kỳ đầu phiên mới',
         'Phiên 1 chỉnh SET=(13,34,56); BG đổi thành (1,2,3); vào phiên 2.',
         'Bảng 33 & 34 (spec v6, mục 2.7.4 & 2.8): chu kỳ capture đã ở SET_HOUR nên hiển thị SET của phiên trước trong 1 clk; từ chu kỳ sau hiển thị bản chụp mới.',
         'Chu kỳ capture: OUT=SET cũ (13,34,56). Chu kỳ sau: OUT=SET=(1,2,3).',
         'Capture: OUT=(13,34,56); chu kỳ sau OUT=SET=(1,2,3).'),
        ('TMR-04', 'timer_counter', 'Toàn khối timer', 'Capture trùng nhịp tăng giây',
         '(a) BG đổi cùng cạnh vào SET_HOUR; (b) BG đổi đúng cạnh capture.',
         'Bảng 34 (spec v6, mục 2.7.2 & 2.8): (a) chụp giá trị sau lần tăng; (b) chụp giá trị trước cạnh capture.',
         '(a) set_sec=57; (b) set_sec=56.', '(a) set_sec=57; (b) set_sec=56.'),
    ],
    '07_System': [
        ('SYS-11', 'hms_timer', 'hms_timer', 'Đo thời gian timeout', 'Vào chỉnh bằng nhấn đúp, không thao tác, chờ về NORMAL.',
         'Timeout 5-6 s kể từ khi vào cài đặt (mục 2.4); không nạp khi chưa chỉnh.', '5 s ≤ thời gian chờ ≤ 6 s; update_en=0.',
         'Đo được 5.937 s (23 750 clk, 1 s = 4000 clk); update_en=0.'),
        ('SYS-12', 'hms_timer', 'hms_timer', 'SEL đồng thời UP/DOWN qua nút thô', 'Nhấn SEL+UP ở SET_HOUR, SEL+DOWN ở SET_MIN, SEL+UP ở SET_SEC.',
         'Bảng 34 (spec v6, mục 2.8): SEL ưu tiên, chỉ chuyển trường hoặc kết thúc; không chỉnh.', 'state 1->2->3->0; SET không đổi; changed=0; update_en=0.',
         'Hai tick trùng chu kỳ thật sự; state 2,3,0; SET giữ nguyên; changed=0; update_en=0.'),
        ('SYS-13', 'hms_timer', 'hms_timer', 'Lưu bằng SEL + hiển thị chu kỳ capture', 'Chỉnh giờ +1, kết thúc bằng SEL; 2 s sau vào phiên mới.',
         'Bảng 33 & 34 (spec v6, mục 2.7.4 & 2.8): nạp đồng thời ba trường đúng một lần; chu kỳ capture phiên mới hiển thị SET của phiên trước.', 'BG=SET tại cạnh kết thúc; 1 xung update_en; chu kỳ capture: OUT=SET cũ ≠ BG.',
         'BG=SET tại cạnh commit; update_en=1 xung; capture-cycle OUT=SET cũ (1:0:0) ≠ BG.'),
        ('SYS-14', 'hms_timer', 'hms_timer', 'Thoát bằng SEL không chỉnh', 'Vào chỉnh, SEL ×3 không UP/DOWN.',
         'Không phát update_en; nền vẫn chạy.', 'state=0; update_en=0; bg_sec tăng 1 sau 1 s; OUT=BG.',
         'state=0; update_en=0; bg_sec +1; OUT=BG.'),
        ('SYS-15', 'hms_timer', 'hms_timer', '23:59:59 -> 00:00:00 tại TOP', 'Đặt 23:59:59 bằng DOWN (0->23, 0->59, giây->59), lưu, chờ 1 tick.',
         'Biên thời gian nền và chỉnh quay vòng tại TOP.', 'BG=23:59:59 tại commit; sau tick: OUT=00:00:00.',
         'BG=23:59:59; sau tick OUT=00:00:00.'),
        ('SYS-16', 'hms_timer', 'hms_timer', 'Nhấn SEL 3 lần nhanh', 'Ba lần nhấn SEL cách nhau 50 ms.',
         'Lần 2 vào SET_HOUR; lần 3 chuyển SET_MIN.', '1 xung double; state=2.', 'double=1; state=2.'),
        ('SYS-17', 'hms_timer', 'hms_timer', 'Lần nhấn 2 quá cửa sổ', 'SEL, chờ 400 ms, SEL, rồi SEL ngay.',
         'Quá 300 ms không vào chỉnh; lần muộn mở cửa sổ mới.', 'Sau lần 2: state=0. Sau lần 3: state=1.', 'state=0 rồi state=1.'),
        ('SYS-18', 'hms_timer', 'hms_timer', 'Giữ SEL khi nhả reset', 'sel_in=1 trong và sau reset.',
         'Mức nhấn phải qua debounce đủ thời gian; chỉ 1 sự kiện.', 'Trước 10 ms: 0 sel_tick; sau 25 ms: 1 sel_tick; state=0.',
         '9 ms: 0 xung; 25 ms: 1 xung; không xung thừa; state=0.'),
        ('SYS-19', 'hms_timer', 'hms_timer', 'UP+DOWN khởi động lại timeout', 'Vào chỉnh, chờ 3 s, nhấn UP+DOWN, chờ timeout.',
         'Không chỉnh, không changed, nhưng khởi động lại timeout.', 'SET không đổi; changed=0; timeout 5-6 s tính từ UP+DOWN.',
         'SET giữ; changed=0; timeout sau 5.888 s kể từ UP+DOWN.'),
        ('SYS-20', 'hms_timer', 'hms_timer', 'Assertion chạy suốt mô phỏng', 'Monitor A1-A6 trên toàn bộ SYS-11..19.',
         'A1 xung 1 clk; A2 update_en -> NORMAL; A3 miền/X; A4 mux2_1 theo trạng thái (NORMAL -> BG, chỉnh -> SET); A5 phím không trùng tick_1hz; A6 chu kỳ tick_1hz = 1 s.',
         'Số vi phạm A1..A6 = 0.', '0 vi phạm ở cả 6 monitor (86 707 chu kỳ, 9 chu kỳ capture).'),
        ('SYS-22', 'hms_timer', 'hms_timer', 'Black-box TOP + scoreboard + coverage',
         'tb_hms_wave: chỉ lái clk/rst_n/sel_in/up_in/down_in, chỉ đọc h/m/s_out; ~40 bước kịch bản người dùng.',
         'Mô hình tham chiếu (verify/testbench/env/hms_ref_model.v) dự đoán đầu ra mỗi chu kỳ; 81 bin functional coverage (verify/testbench/env/hms_func_cov.v) trong 10 nhóm.',
         'DUT = mô hình ở mọi chu kỳ; mọi check directed PASS; coverage 81/81 (100%).',
         '__WAVE__'),
        ('SYS-23', 'hms_timer', 'hms_timer', 'Ngẫu nhiên có ràng buộc, nhiều seed',
         'tb_hms_rand (simulation.sh random): mỗi seed 300 thao tác ngẫu nhiên theo trọng số — nhấn tổ hợp phím, nhấn đúp nhanh/chậm, rung, nhiễu, kéo về biên, chờ timeout, nhấn 3 lần, giữ lâu, qua nửa đêm, reset.',
         'Black-box + mô hình tham chiếu so sánh mỗi chu kỳ; gộp functional coverage nhiều seed (coverage closure).',
         'Mọi seed PASS; 0 sai lệch; coverage gộp 81/81 ở ngưỡng >= 2 lần.',
         '__RAND__'),
    ],
}

HEADER_ROW = {'01_Clock_divider': 4}
results = {}  # sheet -> list of status

for sheet, path in sheet_file.items():
    if sheet == '00_Tong_quan':
        continue
    xml = txt(path)
    first = HEADER_ROW.get(sheet, 3) + 1
    ids, last = row_ids(xml, first)
    # sua hang co san
    for cid, cols in EDIT.get(sheet, {}).items():
        r = ids[cid]
        for col, val in cols.items():
            if col == 'J*':
                continue
            xml = set_cell(xml, '%s%d' % (col, r), val)
    # them hang moi
    for row in NEW.get(sheet, []):
        cid = row[0]
        vals = list(row)
        if vals[7] == '__CLK06__':          # ket qua thuc te doc tu log nhom 01
            vals[7] = 'Chưa chạy (log nhóm 01 chưa có CLK-06).'
            p01 = os.path.join(LOGS, '01_Clock_divider.log')
            for line in (read_lines(p01) if os.path.exists(p01) else []):
                m = re.search(r'ACTUAL CLK-06: (.*)', line)
                if m:
                    vals[7] = m.group(1).strip() + '.'
        if vals[7] == '__RAND__':
            st_r, note_r = log_status(sheet, cid)
            vals[7] = ('; '.join(p.strip() for p in note_r.split('|')[1:]) + '.') if st_r != 'CHƯA CHẠY' else 'Chưa chạy.'
        if vals[7] == '__WAVE__':
            st_w, note_w = log_status(sheet, cid)
            parts = [p.strip() for p in note_w.split('|')]
            vals[7] = '; '.join(p for p in parts[1:4] if p) + '.' if st_w != 'CHƯA CHẠY' else 'Chưa chạy.'
        if cid in ids:
            raise SystemExit('ID trung: ' + cid)
        xml, last = append_row(xml, first, last, vals + ['', ''])
        ids[cid] = last
    # trang thai + ghi chu tu log cho moi hang
    statuses = []
    for cid, r in sorted(ids.items(), key=lambda kv: kv[1]):
        extra = EDIT.get(sheet, {}).get(cid, {}).get('J*', '')
        is_new = any(cid == n[0] for n in NEW.get(sheet, []))
        if is_new:
            extra = ('Case mới (spec v6). ' + extra).strip()
        if not is_new and not extra:
            # giu phan nhan xet cua ghi chu cu (bo tham chieu log cu)
            m = re.search(r'<c r="J%d"[^>]*t="s"[^>]*><v>(\d+)</v>' % r, xml)
            old = re.sub(r'<[^>]+>', '', ss_items[int(m.group(1))]) if m else ''
            extra = old_remark(cid, old)
        st, note = L(sheet, cid, extra)
        xml = set_cell(xml, 'I%d' % r, st)
        xml = set_cell(xml, 'J%d' % r, note)
        statuses.append(st)
    xml = fix_ranges(xml, first, last, path)
    files[path] = xml.encode('utf8')
    results[sheet] = (first, last, statuses)

# ---------------------------------------------------------------- tong quan
ov_path = sheet_file['00_Tong_quan']
ov = txt(ov_path)
tot = [0, 0, 0, 0, 0]
order = ['01_Clock_divider', '02_Button', '03_FSM', '04_Timeout', '05_Timer_counter', '06_Background', '07_System']
for i, sheet in enumerate(order):
    r = 4 + i
    first, last, sts = results[sheet]
    vals = [len(sts), sts.count('PASS'), sts.count('FAIL'), sts.count('CHƯA CHẠY'), sts.count('CẦN CHỐT')]
    tot = [a + b for a, b in zip(tot, vals)]
    ov = re.sub(r"('%s'!)([A-Z])(\d+):([A-Z])(\d+)" % sheet,
                lambda m: "%s%s%d:%s%d" % (m.group(1), m.group(2), first, m.group(4), last), ov)
    for col, v in zip('BCDEF', vals):
        ov = re.sub(r'(<c r="%s%d"[^>]*>(?:<f>[^<]*</f>))<v>[^<]*</v>' % (col, r), r'\g<1><v>%d</v>' % v, ov)
    g = (vals[1] + vals[2]) / vals[0] if vals[0] else 0
    h = vals[1] / vals[0] if vals[0] else 0
    ov = re.sub(r'(<c r="G%d"[^>]*>(?:<f[^>]*?/>|<f[^>]*>[^<]*</f>))<v>[^<]*</v>' % r, r'\g<1><v>%s</v>' % repr(g), ov)
    ov = re.sub(r'(<c r="H%d"[^>]*>(?:<f[^>]*?/>|<f[^>]*>[^<]*</f>))<v>[^<]*</v>' % r, r'\g<1><v>%s</v>' % repr(h), ov)
for col, v in zip('BCDEF', tot):
    ov = re.sub(r'(<c r="%s11"[^>]*>(?:<f>[^<]*</f>))<v>[^<]*</v>' % col, r'\g<1><v>%d</v>' % v, ov)
ov = re.sub(r'(<c r="G11"[^>]*>(?:<f[^>]*?/>|<f[^>]*>[^<]*</f>))<v>[^<]*</v>', r'\g<1><v>%s</v>' % repr((tot[1] + tot[2]) / tot[0]), ov)
ov = re.sub(r'(<c r="H11"[^>]*>(?:<f[^>]*?/>|<f[^>]*>[^<]*</f>))<v>[^<]*</v>', r'\g<1><v>%s</v>' % repr(tot[1] / tot[0]), ov)

n_checks = 0
for lg in ['01_Clock_divider.log', '02_Button.log', '03_FSM.log', '04_Timeout.log', '05_Timer_counter.log',
           '06_Background.log', '07_System.log', '08_Button_top.log', '09_System_spec.log', '11_Wave.log']:
    s = parse_log(lg)[1]
    n_checks += s[0] if s else 0
ov = set_cell(ov, 'A2', 'Theo Spec v6 (dựng trên v5) • %d case • 7 nhóm • %s checks • %d/%d log'
              % (tot[0], format(n_checks, ',').replace(',', '.'),
                 len(ALL_LOGS) - len(MISSING_LOGS), len(ALL_LOGS)))

NOTES = [
    ('Thay đổi RTL','RTL theo Spec v6 (dựng trên v5): timeout dùng tick_1hz tại xung thứ 6 (5-6 s), xung 1 clk, cờ fired, phím ưu tiên khởi động lại (mục 2.4).'),
    ('', 'controller (mục 2.7.3): finish = timeout_5s | (state_sec & sel_tick) (Bảng 31), enable = edit_mode & ~sel_tick & (up_tick ^ down_tick); changed chỉ xóa khi finish (Bảng 32).'),
    ('', 'edit_value (mục 2.7.2) tự tạo capture, giữ giá trị khi finish (ưu tiên capture > finish > enable); mux2_1 (Bảng 33) chỉ chọn theo current_state; double_click (Bảng 22) hết hạn ưu tiên.'),
    ('', 'Thêm reset_sync (mục 2.2: assert bất đồng bộ / deassert đồng bộ sau 2 cạnh clk) tại hms_timer; độ rộng mọi bộ đếm tính bằng $clog2 (Bảng 4).'),
    ('Expected đã sửa', 'TO-03/06/07, DC-04: lấy theo spec v6 thay vì RTL cũ. BTN-02/03: đồng bộ kịch bản nhả/nhấn lại & ép cứng cùng chu kỳ. EDT-07/08: +6 check sát biên (22->23, 58->59, 1->0). CTL-01/03/04/05/06: thao tác sau chu kỳ capture.'),
    ('Case mới', '+34 case: SYN-04, DB-09/10, EDG-05, DC-07..09, FSM-10/11, TO-09..12, EDT-12, CTL-07..09, MUX-03, TMR-03/04, CLK-06/07, SYS-11..20, SYS-22/23.'),
    ('TB & SVA mới', 'tb_hms_spec (TOP + monitor A1-A6); tb_hms_wave (black-box, mô hình tham chiếu, 81 bin coverage); tb_hms_rand (ngẫu nhiên 30 seed); verify/testbench/sva (7 module SVA gắn bằng bind); CLK-06: bộ chia tần 1000×1000.'),
    ('Bằng chứng', 'Mô hình tham chiếu v6 bắt đúng 11 chu kỳ capture khác biệt khi chạy trên RTL v5.1 cũ. Mutation test (10 lỗi): cả 10/10 bị bắt; sau khi thêm check sát biên ở EDT-07/08, riêng TB khối đã bắt trọn 10/10 lỗi (TB black-box bắt 8/10 do 2 lỗi ưu tiên nội bộ bị chặn bởi ràng buộc pha +2 clk tại TOP).'),
    ('Thư mục', 'code/rtl, code/verify/testbench/{tb/unit|subsys|top, env, sva, filelists}, code/verify/testbench/sim/{logs, waves, cov}, code/verify/testbench/scripts, code/verify/fpga, code/synthesis. Xem code/README.md.'),
    ('Lưu ý', 'Trạng thái và số check lấy tự động từ log mô phỏng (verify/testbench/scripts/update_test_plan.py). %s' % (
        ('Chưa có log: %s -> các case liên quan để CHƯA CHẠY.' % ', '.join(MISSING_LOGS)) if MISSING_LOGS
        else ('Đủ 10/10 log directed' + (' + %d seed ngẫu nhiên.' % RSTAT['seeds'] if RSTAT else '.')))),
    ('Ngoài phạm vi RTL', 'Metastability vật lý thực tế (cần phân tích CDC/RDC chuyên dụng & thư viện cell) và mô phỏng Gate-level / kiểm thử trên phần cứng FPGA.'),
]
for i, (a, b) in enumerate(NOTES):
    r = 14 + i
    if a:
        ov = set_cell(ov, 'A%d' % r, a)
    ov = set_cell(ov, 'B%d' % r, b)
files[ov_path] = ov.encode('utf8')

# ep Excel tinh lai cong thuc khi mo
wb2 = txt('xl/workbook.xml')
if '<calcPr' in wb2:
    if 'fullCalcOnLoad' not in wb2:
        wb2 = wb2.replace('<calcPr', '<calcPr fullCalcOnLoad="1"', 1)
else:
    wb2 = wb2.replace('</workbook>', '<calcPr fullCalcOnLoad="1"/></workbook>')
files['xl/workbook.xml'] = wb2.encode('utf8')

# shared strings
head = re.match(r'(.*?<sst[^>]*>)', ss_xml, re.S).group(1)
head = re.sub(r'count="\d+"', 'count="%d"' % len(ss_items), head)
head = re.sub(r'uniqueCount="\d+"', 'uniqueCount="%d"' % len(ss_items), head)
files['xl/sharedStrings.xml'] = (head + ''.join(ss_items) + '</sst>').encode('utf8')

with zipfile.ZipFile(DST, 'w', zipfile.ZIP_DEFLATED) as out:
    for n, data in files.items():
        out.writestr(n, data)

for sheet in order:
    f, l, s = results[sheet]
    print('%-18s rows %d..%d  total=%d PASS=%d FAIL=%d CHUA_CHAY=%d' % (sheet, f, l, len(s), s.count('PASS'), s.count('FAIL'), s.count('CHƯA CHẠY')))
print('TOTAL', tot, 'checks', n_checks)
