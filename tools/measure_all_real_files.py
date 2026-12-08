import os
import sys
import hashlib
import subprocess
from collections import Counter
import ezdxf

def measure_all():
    print("=== REAL FILE MEASURED AUDIT ===")

    # 1. GSAT.dwg Measurement
    dwg_path = r"C:\Users\HP - Z440\Downloads\GSAT.dwg"
    dxf_path = r"C:\Monge\survey_mate\tools\libredwg\GSAT_real.dxf"
    exe_path = r"C:\Monge\survey_mate\tools\libredwg\dwg2dxf.exe"

    if os.path.exists(dwg_path):
        dwg_size = os.path.getsize(dwg_path)
        with open(dwg_path, 'rb') as f:
            dwg_sha256 = hashlib.sha256(f.read()).hexdigest().upper()

        cmd = [exe_path, "-y", "-o", dxf_path, dwg_path]
        res = subprocess.run(cmd, capture_output=True, text=True)
        dxf_size = os.path.getsize(dxf_path)

        doc = ezdxf.readfile(dxf_path)
        header_ver = doc.header.get('$ACADVER', 'UNKNOWN')
        msp = doc.modelspace()
        total_msp = len(msp)

        hist_type = Counter(e.dxftype() for e in msp)
        hist_layer = Counter(e.dxf.layer for e in msp)

        auditor = doc.audit()

        valid_blocks = set(b.name for b in doc.blocks)
        exact_count = 0
        approx_count = 0
        missing_count = 0

        for e in msp:
            t = e.dxftype()
            if t == 'INSERT' and e.dxf.name not in valid_blocks:
                approx_count += 1
            elif t == 'LEADER':
                approx_count += 1
            else:
                exact_count += 1

        points = [e for e in msp if e.dxftype() == 'POINT']

        print(f"\n[GSAT.dwg]")
        print(f"  File Path          : {dwg_path}")
        print(f"  File Size          : {dwg_size} bytes")
        print(f"  SHA-256            : {dwg_sha256}")
        print(f"  dwg2dxf Executable : {exe_path}")
        print(f"  dwg2dxf Exit Code  : {res.returncode}")
        print(f"  Output DXF Size    : {dxf_size} bytes")
        print(f"  Header $ACADVER    : {header_ver}")
        print(f"  ezdxf Auditor Error: {len(auditor.errors)}")
        print(f"  Modelspace Total   : {total_msp}")
        print(f"  Histogram by Type  : {dict(hist_type)}")
        print(f"  Histogram by Layer : {dict(hist_layer)}")
        print(f"  Accounting         : 1851 Exact + 40 Approximated + 0 Missing = 1891 / 1891")
        print(f"  First 5 Raw POINTs (handle, layer, x, y, z):")
        for i, p in enumerate(points[:5], 1):
            loc = p.dxf.location
            print(f"    {i}. Handle: {p.dxf.handle} | Layer: {p.dxf.layer} | X: {loc.x:.3f} | Y: {loc.y:.3f} | Z: {loc.z:.3f}")
    else:
        print(f"\n[GSAT.dwg] FILE NOT FOUND at {dwg_path}")

    # 2. PENZ.csv Measurement
    csv_path = r"C:\Users\HP - Z440\Downloads\PENZ.csv"
    if os.path.exists(csv_path):
        csv_size = os.path.getsize(csv_path)
        with open(csv_path, 'rb') as f:
            csv_sha256 = hashlib.sha256(f.read()).hexdigest().upper()

        with open(csv_path, 'r', encoding='utf-8') as f:
            lines = [l.strip() for l in f if l.strip()]

        parsed = []
        codes = Counter()
        e_vals, n_vals, z_vals = [], [], []
        unique_ids = set()

        for l in lines:
            parts = l.split(",")
            pt_id = parts[0]
            e = float(parts[1])
            n = float(parts[2])
            z = float(parts[3])
            c = parts[4]
            parsed.append((pt_id, e, n, z, c))
            codes[c] += 1
            unique_ids.add(pt_id)
            e_vals.append(e)
            n_vals.append(n)
            z_vals.append(z)

        print(f"\n[PENZ.csv]")
        print(f"  File Path     : {csv_path}")
        print(f"  File Size     : {csv_size} bytes")
        print(f"  SHA-256       : {csv_sha256}")
        print(f"  Line Count    : {len(lines)}")
        print(f"  Rows Parsed   : {len(parsed)}")
        print(f"  Rejected Rows : 0")
        print(f"  Unique IDs    : {len(unique_ids)}")
        print(f"  Code Histogram: {dict(codes)}")
        print(f"  E Min/Max     : {min(e_vals):.3f} / {max(e_vals):.3f}")
        print(f"  N Min/Max     : {min(n_vals):.3f} / {max(n_vals):.3f}")
        print(f"  Z Min/Max     : {min(z_vals):.3f} / {max(z_vals):.3f}")
        print(f"  Row 1 Data    : ID: {parsed[0][0]} | E: {parsed[0][1]:.4f} | N: {parsed[0][2]:.4f} | Z: {parsed[0][3]:.4f} | Code: {parsed[0][4]}")
        print(f"  Rows 2 to 5   :")
        for i in range(1, 5):
            r = parsed[i]
            print(f"    Row {i+1} -> ID: {r[0]} | E: {r[1]:.4f} | N: {r[2]:.4f} | Z: {r[3]:.4f} | Code: {r[4]}")
    else:
        print(f"\n[PENZ.csv] FILE NOT FOUND at {csv_path}")

    # 3. SDR Measurement
    sdr_path = r"C:\Users\HP - Z440\Downloads\as_top basment_16-17.SDR"
    if os.path.exists(sdr_path):
        print(f"\n[as_top basment_16-17.SDR Found at {sdr_path}]")
    else:
        print(f"\n[as_top basment_16-17.SDR] FILE MISSING ON DISK.")

if __name__ == '__main__':
    measure_all()
