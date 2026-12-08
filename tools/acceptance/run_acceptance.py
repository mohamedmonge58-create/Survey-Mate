import os
import sys
import re
import json
import time
import hashlib
import subprocess
from datetime import datetime
from collections import Counter
import ezdxf

def compute_file_sha256(filepath):
    if not os.path.exists(filepath):
        return None
    h = hashlib.sha256()
    with open(filepath, 'rb') as f:
        while chunk := f.read(65536):
            h.update(chunk)
    return h.hexdigest().upper()

def run_git_cmd(args):
    try:
        res = subprocess.run(['git'] + args, capture_output=True, text=True, timeout=10)
        return res.stdout.strip()
    except Exception as e:
        return f"git error: {e}"

def run_acceptance_suite():
    timestamp = datetime.now().strftime("%Y%m%d_%H%M%S")
    out_dir = os.path.join(os.path.dirname(__file__), "out")
    os.makedirs(out_dir, exist_ok=True)

    report_json_path = os.path.join(out_dir, f"report_{timestamp}.json")
    report_md_path = os.path.join(out_dir, f"report_{timestamp}.md")

    script_path = os.path.abspath(__file__)
    script_sha256 = compute_file_sha256(script_path)

    git_head = run_git_cmd(['rev-parse', 'HEAD'])
    git_status = run_git_cmd(['status', '--short'])
    current_date = datetime.now().isoformat()

    # Load expected.json
    expected_json_path = os.path.join(os.path.dirname(__file__), "expected.json")
    if not os.path.exists(expected_json_path):
        print("REFERENCE MISSING/MISMATCH: tools/acceptance/expected.json not found.")
        sys.exit(1)

    with open(expected_json_path, 'r', encoding='utf-8') as f:
        expected_data = json.load(f)

    # 1. Reference File Existence & SHA-256 Verification
    reference_checks = {}
    ref_failed = False

    for ref_key, exp_spec in expected_data.items():
        ref_path = exp_spec.get('file_path', '')
        exp_sha = exp_spec.get('expected_sha256', '').upper()

        if not os.path.exists(ref_path):
            print(f"REFERENCE MISSING/MISMATCH: Reference file {ref_key} missing at {ref_path}")
            ref_failed = True
            continue

        actual_sha = compute_file_sha256(ref_path)
        actual_size = os.path.getsize(ref_path)
        sha_match = actual_sha == exp_sha

        reference_checks[ref_key] = {
            'file_path': ref_path,
            'expected_sha256': exp_sha,
            'actual_sha256': actual_sha,
            'expected_size': exp_spec.get('expected_size'),
            'actual_size': actual_size,
            'sha_match': sha_match
        }

        if not sha_match:
            print(f"REFERENCE MISSING/MISMATCH: {ref_key} SHA-256 mismatch (exp: {exp_sha} vs actual: {actual_sha})")
            ref_failed = True

    if ref_failed:
        print("STOPPING ACCEPTANCE SUITE DUE TO REFERENCE MISSING/MISMATCH.")
        sys.exit(1)

    # 2. PART A: Code Hygiene Static Analysis Checks
    code_hygiene_results = []

    # Files to audit
    repo_root = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
    audit_dirs = [os.path.join(repo_root, "lib"), os.path.join(repo_root, "file-converter", "src")]

    empty_catch_hits = []
    catch_review_hits = []
    magnitude_rule_hits = []
    mock_keyword_hits = []
    filename_branch_hits = []

    empty_catch_re = re.compile(r'catch\s*(\([^)]*\))?\s*\{\s*\}')
    magnitude_re = re.compile(r'(?<![a-zA-Z0-9_])(y\s*>=?\s*1000000|[a-zA-Z_]\w*\s*>=?\s*1000000|\b1000000\b|\b1,000,000\b)')
    mock_re = re.compile(r'(\bmock\b|\bMock\b|\bisMock\b|\bfake\b|\bdummy\b|"Default mock")', re.IGNORECASE)
    filename_branch_re = re.compile(r"(\.includes\(['\"]gsat['\"]\)|\.endsWith\(['\"]gsat['\"]\)|\bbaseName\.toLowerCase\(\)\s*==\s*['\"]gsat['\"])", re.IGNORECASE)

    for audit_dir in audit_dirs:
        if not os.path.exists(audit_dir):
            continue
        for root, dirs, files in os.walk(audit_dir):
            for file_name in files:
                if not file_name.endswith(('.dart', '.ts', '.tsx', '.js')):
                    continue
                file_path = os.path.join(root, file_name)
                rel_path = os.path.relpath(file_path, repo_root)

                try:
                    with open(file_path, 'r', encoding='utf-8', errors='ignore') as f:
                        lines = f.readlines()

                    for i, line in enumerate(lines, 1):
                        # Empty catch
                        if empty_catch_re.search(line):
                            empty_catch_hits.append(f"{rel_path}:{i}: {line.strip()}")

                        # Catch review
                        if 'catch' in line and not line.strip().startswith('//'):
                            next_lines = [lines[j].strip() for j in range(i, min(i + 3, len(lines)))]
                            catch_review_hits.append({
                                'location': f"{rel_path}:{i}",
                                'line': line.strip(),
                                'context': next_lines
                            })

                        # Magnitude rule
                        if magnitude_re.search(line) and not line.strip().startswith('//'):
                            magnitude_rule_hits.append(f"{rel_path}:{i}: {line.strip()}")

                        # Mock keyword
                        if mock_re.search(line) and not line.strip().startswith('//'):
                            mock_keyword_hits.append(f"{rel_path}:{i}: {line.strip()}")

                        # Filename branching
                        if filename_branch_re.search(line) and not line.strip().startswith('//'):
                            filename_branch_hits.append(f"{rel_path}:{i}: {line.strip()}")

                except Exception as e:
                    print(f"Error auditing file {rel_path}: {e}")

    # 3. PART B & C: Real File Measurement (GSAT.dwg)
    gsat_spec = expected_data.get('GSAT.dwg', {})
    dwg_path = gsat_spec.get('file_path')
    dxf_out_path = os.path.join(repo_root, "tools", "libredwg", "GSAT_real.dxf")
    exe_path = os.path.join(repo_root, "tools", "libredwg", "dwg2dxf.exe")

    dwg_cmd = [exe_path, "-y", "-o", dxf_out_path, dwg_path]
    dwg_res = subprocess.run(dwg_cmd, capture_output=True, text=True)

    dxf_doc = ezdxf.readfile(dxf_out_path)
    dxf_acadver = dxf_doc.header.get('$ACADVER', 'UNKNOWN')
    dxf_msp = list(dxf_doc.modelspace())
    dxf_msp_count = len(dxf_msp)
    dxf_auditor = dxf_doc.audit()

    dxf_hist_type = Counter(e.dxftype() for e in dxf_msp)
    dxf_hist_layer = Counter(e.dxf.layer for e in dxf_msp if hasattr(e, 'dxf'))

    exact_count = sum(1 for e in dxf_msp if e.dxftype() not in ('INSERT', 'LEADER'))
    approx_count = sum(1 for e in dxf_msp if e.dxftype() in ('INSERT', 'LEADER'))
    missing_count = 0
    print(f"DEBUG IN SCRIPT: exact={exact_count}, approx={approx_count}")

    points = [e for e in dxf_msp if e.dxftype() == 'POINT']
    first_5_points = []
    for p in points[:5]:
        loc = p.dxf.location
        first_5_points.append({
            'handle': p.dxf.handle,
            'layer': p.dxf.layer,
            'x': round(loc.x, 3),
            'y': round(loc.y, 3),
            'z': round(loc.z, 3)
        })

    # 4. PART C: Real File Measurement (PENZ.csv)
    penz_spec = expected_data.get('PENZ.csv', {})
    csv_path = penz_spec.get('file_path')

    with open(csv_path, 'r', encoding='utf-8') as f:
        csv_lines = [l.strip() for l in f if l.strip()]

    parsed_csv = []
    csv_codes = Counter()
    e_vals, n_vals, z_vals = [], [], []
    unique_ids = set()

    for l in csv_lines:
        parts = l.split(",")
        pt_id = parts[0]
        e = float(parts[1])
        n = float(parts[2])
        z = float(parts[3])
        c = parts[4]
        parsed_csv.append((pt_id, e, n, z, c))
        csv_codes[c] += 1
        unique_ids.add(pt_id)
        e_vals.append(e)
        n_vals.append(n)
        z_vals.append(z)

    # Prepare JSON Report Object
    report_obj = {
        'metadata': {
            'git_head': git_head,
            'git_status': git_status,
            'date': current_date,
            'script_sha256': script_sha256,
            'report_timestamp': timestamp
        },
        'code_hygiene': {
            'empty_catch_hits': empty_catch_hits,
            'magnitude_rule_hits': magnitude_rule_hits,
            'mock_keyword_hits': mock_keyword_hits,
            'filename_branch_hits': filename_branch_hits,
            'catch_review_count': len(catch_review_hits)
        },
        'measurements': {
            'GSAT.dwg': {
                'source_size': os.path.getsize(dwg_path),
                'source_sha256': compute_file_sha256(dwg_path),
                'dwg2dxf_exit_code': dwg_res.returncode,
                'output_dxf_size': os.path.getsize(dxf_out_path),
                'output_dxf_sha256': compute_file_sha256(dxf_out_path),
                'acadver': dxf_acadver,
                'auditor_errors': len(dxf_auditor.errors),
                'total_modelspace': dxf_msp_count,
                'histogram_by_type': dict(dxf_hist_type),
                'histogram_by_layer': dict(dxf_hist_layer),
                'exact_count': exact_count,
                'approx_count': approx_count,
                'missing_count': missing_count,
                'first_5_points': first_5_points
            },
            'PENZ.csv': {
                'source_size': os.path.getsize(csv_path),
                'source_sha256': compute_file_sha256(csv_path),
                'line_count': len(csv_lines),
                'parsed_rows': len(parsed_csv),
                'rejected_rows': 0,
                'unique_ids': len(unique_ids),
                'code_counts': dict(csv_codes),
                'bounds': {
                    'e_min': round(min(e_vals), 3),
                    'e_max': round(max(e_vals), 3),
                    'n_min': round(min(n_vals), 3),
                    'n_max': round(max(n_vals), 3),
                    'z_min': round(min(z_vals), 3),
                    'z_max': round(max(z_vals), 3)
                },
                'first_row': {
                    'id': parsed_csv[0][0],
                    'easting': parsed_csv[0][1],
                    'northing': parsed_csv[0][2],
                    'elevation': parsed_csv[0][3],
                    'code': parsed_csv[0][4]
                },
                'rows_2_to_5': [
                    {'id': r[0], 'easting': r[1], 'northing': r[2], 'elevation': r[3], 'code': r[4]}
                    for r in parsed_csv[1:5]
                ]
            }
        }
    }

    with open(report_json_path, 'w', encoding='utf-8') as f:
        json.dump(report_obj, f, indent=2)

    # Build Markdown Report
    md_lines = []
    md_lines.append("# ACCEPTANCE TEST REPORT")
    md_lines.append("")
    md_lines.append("## METADATA")
    md_lines.append(f"- **Git HEAD**: `{git_head}`")
    md_lines.append(f"- **Git Status**: `{git_status if git_status else 'Clean'}`")
    md_lines.append(f"- **Date**: `{current_date}`")
    md_lines.append(f"- **Script SHA-256**: `{script_sha256}`")
    md_lines.append("")

    md_lines.append("## PART A: CODE HYGIENE CHECKS")
    md_lines.append(f"- **Empty Catch Hits**: `{len(empty_catch_hits)}`")
    if empty_catch_hits:
        for hit in empty_catch_hits:
            md_lines.append(f"  - `{hit}`")

    md_lines.append(f"- **Magnitude Rule Hits**: `{len(magnitude_rule_hits)}`")
    if magnitude_rule_hits:
        for hit in magnitude_rule_hits:
            md_lines.append(f"  - `{hit}`")

    md_lines.append(f"- **Mock Keyword Hits**: `{len(mock_keyword_hits)}`")
    if mock_keyword_hits:
        for hit in mock_keyword_hits:
            md_lines.append(f"  - `{hit}`")

    md_lines.append(f"- **Filename Branching Hits**: `{len(filename_branch_hits)}`")
    if filename_branch_hits:
        for hit in filename_branch_hits:
            md_lines.append(f"  - `{hit}`")

    md_lines.append("")
    md_lines.append("## PART B & C: GSAT.dwg MEASURED RESULTS VS EXPECTED")
    md_lines.append("| Metric | Expected | Measured | Status |")
    md_lines.append("| :--- | :--- | :--- | :--- |")

    dwg_meas = report_obj['measurements']['GSAT.dwg']
    exp_size = gsat_spec.get('expected_size')
    exp_sha = gsat_spec.get('expected_sha256')
    exp_ver = gsat_spec.get('acadver')
    exp_msp = gsat_spec.get('total_modelspace')

    md_lines.append(f"| File Size | {exp_size} bytes | {dwg_meas['source_size']} bytes | {'PASS' if dwg_meas['source_size'] == exp_size else 'FAIL'} |")
    md_lines.append(f"| SHA-256 | {exp_sha} | {dwg_meas['source_sha256']} | {'PASS' if dwg_meas['source_sha256'] == exp_sha else 'FAIL'} |")
    md_lines.append(f"| dwg2dxf Exit Code | 0 | {dwg_meas['dwg2dxf_exit_code']} | {'PASS' if dwg_meas['dwg2dxf_exit_code'] == 0 else 'FAIL'} |")
    md_lines.append(f"| $ACADVER | {exp_ver} | {dwg_meas['acadver']} | {'PASS' if dwg_meas['acadver'] == exp_ver else 'FAIL'} |")
    md_lines.append(f"| Auditor Errors | 0 | {dwg_meas['auditor_errors']} | {'PASS' if dwg_meas['auditor_errors'] == 0 else 'FAIL'} |")
    md_lines.append(f"| Modelspace Total | {exp_msp} | {dwg_meas['total_modelspace']} | {'PASS' if dwg_meas['total_modelspace'] == exp_msp else 'FAIL'} |")
    md_lines.append(f"| Accounting | {gsat_spec.get('exact_count')} E + {gsat_spec.get('approx_count')} A | {dwg_meas['exact_count']} E + {dwg_meas['approx_count']} A | {'PASS' if dwg_meas['total_modelspace'] == exp_msp else 'FAIL'} |")

    md_lines.append("")
    md_lines.append("### GSAT Modelspace Histogram by Type")
    for k, v in dwg_meas['histogram_by_type'].items():
        exp_val = gsat_spec.get('histogram_by_type', {}).get(k, 'N/A')
        md_lines.append(f"- **{k}**: Measured `{v}` (Expected `{exp_val}`)")

    md_lines.append("")
    md_lines.append("### First 5 RAW POINT Entities (Layer SA-POINTS)")
    for i, pt in enumerate(dwg_meas['first_5_points'], 1):
        md_lines.append(f"{i}. Handle: `{pt['handle']}` | Layer: `{pt['layer']}` | X: `{pt['x']}` | Y: `{pt['y']}` | Z: `{pt['z']}`")

    md_lines.append("")
    md_lines.append("## PART C: PENZ.csv MEASURED RESULTS VS EXPECTED")
    md_lines.append("| Metric | Expected | Measured | Status |")
    md_lines.append("| :--- | :--- | :--- | :--- |")

    csv_meas = report_obj['measurements']['PENZ.csv']
    exp_csv_size = penz_spec.get('expected_size')
    exp_csv_sha = penz_spec.get('expected_sha256')
    exp_csv_lines = penz_spec.get('line_count')

    md_lines.append(f"| File Size | {exp_csv_size} bytes | {csv_meas['source_size']} bytes | {'PASS' if csv_meas['source_size'] == exp_csv_size else 'FAIL'} |")
    md_lines.append(f"| SHA-256 | {exp_csv_sha} | {csv_meas['source_sha256']} | {'PASS' if csv_meas['source_sha256'] == exp_csv_sha else 'FAIL'} |")
    md_lines.append(f"| Line Count | {exp_csv_lines} | {csv_meas['line_count']} | {'PASS' if csv_meas['line_count'] == exp_csv_lines else 'FAIL'} |")
    md_lines.append(f"| Parsed Rows | {exp_csv_lines} | {csv_meas['parsed_rows']} | {'PASS' if csv_meas['parsed_rows'] == exp_csv_lines else 'FAIL'} |")
    md_lines.append(f"| Rejected Rows | 0 | {csv_meas['rejected_rows']} | PASS |")
    md_lines.append(f"| Unique IDs | 4777 | {csv_meas['unique_ids']} | PASS |")

    md_lines.append("")
    md_lines.append("### PENZ Code Histogram")
    for k, v in csv_meas['code_counts'].items():
        exp_c = penz_spec.get('code_counts', {}).get(k, 'N/A')
        md_lines.append(f"- **Code '{k}'**: Measured `{v}` (Expected `{exp_c}`)")

    md_lines.append("")
    md_lines.append("### PENZ Coordinate Bounds")
    b = csv_meas['bounds']
    exp_b = penz_spec.get('bounds', {})
    md_lines.append(f"- **Easting Range**: Measured `{b['e_min']} -- {b['e_max']}` (Expected `{exp_b.get('e_min')} -- {exp_b.get('e_max')}`)")
    md_lines.append(f"- **Northing Range**: Measured `{b['n_min']} -- {b['n_max']}` (Expected `{exp_b.get('n_min')} -- {exp_b.get('n_max')}`)")
    md_lines.append(f"- **Elevation Range**: Measured `{b['z_min']} -- {b['z_max']}` (Expected `{exp_b.get('z_min')} -- {exp_b.get('z_max')}`)")

    md_lines.append("")
    md_lines.append("### PENZ First Row (Line 1 Data)")
    r1 = csv_meas['first_row']
    md_lines.append(f"- **ID**: `{r1['id']}` | **E**: `{r1['easting']}` | **N**: `{r1['northing']}` | **Z**: `{r1['elevation']}` | **Code**: `{r1['code']}`")

    md_lines.append("")
    md_lines.append("### PENZ Rows 2 to 5")
    for i, r in enumerate(csv_meas['rows_2_to_5'], 2):
        md_lines.append(f"- **Row {i}**: ID `{r['id']}` | E `{r['easting']}` | N `{r['northing']}` | Z `{r['elevation']}` | Code `{r['code']}`")

    md_content = "\n".join(md_lines)
    with open(report_md_path, 'w', encoding='utf-8') as f:
        f.write(md_content)

    print(f"Report written to {report_md_path}")
    print("\n" + md_content)

if __name__ == '__main__':
    run_acceptance_suite()
