import sys
import os
import subprocess
from collections import Counter
import ezdxf
from ezdxf import recover
from ezdxf.addons.drawing import Frontend, RenderContext
from ezdxf.addons.drawing.matplotlib import MatplotlibBackend
from ezdxf.addons.drawing.config import Configuration, BackgroundPolicy, ColorPolicy
import matplotlib.pyplot as plt

def run_honest_audit():
    dwg_path = r"C:\Users\HP - Z440\Downloads\GSAT.dwg"
    dxf_path = r"C:\Monge\survey_mate\tools\libredwg\GSAT_real.dxf"
    png_path = r"C:\Monge\survey_mate\.artifacts\533adc23-1fe1-4165-878b-7b92529eeaa4\GSAT_render_honest.png"
    pdf_path = r"C:\Monge\survey_mate\.artifacts\533adc23-1fe1-4165-878b-7b92529eeaa4\GSAT_render_honest.pdf"

    print("=== TASK A: HONEST COUNT & AUDIT ===")
    doc = ezdxf.readfile(dxf_path)
    msp = doc.modelspace()

    total_modelspace_count = len(msp)
    print(f"Total len(doc.modelspace()): {total_modelspace_count}")

    histogram = Counter(e.dxftype() for e in msp)
    print("\n1. Modelspace Entity Histogram (Must sum to len(msp)):")
    sum_histogram = 0
    for dxftype, count in histogram.most_common():
        print(f"  {dxftype.ljust(15)}: {count}")
        sum_histogram += count
    print(f"Histogram Sum: {sum_histogram} (Matches len(msp): {sum_histogram == total_modelspace_count})")

    insert_entities = [e for e in msp if e.dxftype() == "INSERT"]
    print(f"\n2. INSERT Entity Count: {len(insert_entities)}")

    insert_names_counter = Counter(e.dxf.name for e in insert_entities)
    print("INSERT Names Breakdown:")
    for name, count in insert_names_counter.items():
        layers = set(e.dxf.layer for e in insert_entities if e.dxf.name == name)
        print(f"  Block Name: '{name}' | Count: {count} | Layers: {list(layers)}")

    valid_block_names = set(b.name for b in doc.blocks)
    resolved_inserts = []
    unresolved_inserts = []

    for e in insert_entities:
        block_name = e.dxf.name
        if block_name in valid_block_names:
            resolved_inserts.append(e)
        else:
            unresolved_inserts.append(e)

    print(f"\n3. Block Resolution:")
    print(f"  Resolved INSERTs  : {len(resolved_inserts)}")
    print(f"  Unresolved INSERTs: {len(unresolved_inserts)}")

    print("\n=== TASK B: NEVER SKIP SILENTLY ===")
    skipped_log = []

    def strict_filter_func(entity):
        dxftype = entity.dxftype()
        layer = getattr(entity.dxf, 'layer', '0')

        if dxftype == 'INSERT':
            block_name = entity.dxf.name
            if block_name not in valid_block_names:
                skipped_log.append({
                    'dxftype': dxftype,
                    'layer': layer,
                    'identifier': block_name,
                    'reason': f"INSERT references undefined block '{block_name}'"
                })
                return False

        if dxftype in ('DIMENSION', 'LEADER'):
            try:
                dimstyle_name = entity.dxf.get('dimstyle', None)
                if not dimstyle_name or dimstyle_name not in doc.dimstyles:
                    skipped_log.append({
                        'dxftype': dxftype,
                        'layer': layer,
                        'identifier': str(dimstyle_name),
                        'reason': f"LEADER/DIMENSION references missing dimstyle '{dimstyle_name}'"
                    })
                    return False
            except Exception as ex:
                skipped_log.append({
                    'dxftype': dxftype,
                    'layer': layer,
                    'identifier': 'unknown',
                    'reason': f"Exception inspecting dimstyle: {ex}"
                })
                return False

        return True

    print("\n=== TASK C: RECOVER / XREF CHECK & SECOND OPINION ===")
    xref_blocks = [b.name for b in doc.blocks if "xref" in b.name.lower() or getattr(b, 'is_xref', False)]
    print(f"Doc Xref Blocks: {xref_blocks}")
    print(f"Doc Xrefs Attribute: {getattr(doc, 'xrefs', 'N/A')}")

    # Check dwgread JSON dump if available for *U block definition
    json_path = r"C:\Monge\survey_mate\tools\libredwg\GSAT_out.json"
    u_block_in_json = False
    if os.path.exists(json_path):
        with open(json_path, 'r', encoding='utf-8', errors='ignore') as f:
            content = f.read()
            if '"*U"' in content or '"*U' in content:
                u_block_in_json = True
    print(f"Is '*U' block definition found in LibreDWG JSON dump? {u_block_in_json}")

    # Perform Render with strict filter
    fig = plt.figure(figsize=(16, 12), dpi=300)
    ax = fig.add_axes([0, 0, 1, 1])
    ctx = RenderContext(doc)
    backend = MatplotlibBackend(ax)

    config = Configuration(
        background_policy=BackgroundPolicy.WHITE,
        color_policy=ColorPolicy.BLACK
    )

    frontend = Frontend(ctx, backend, config=config)
    frontend.draw_layout(msp, filter_func=strict_filter_func)
    backend.finalize()

    fig.savefig(png_path, dpi=300, bbox_inches='tight', facecolor='white')
    fig.savefig(pdf_path, format='pdf', bbox_inches='tight', facecolor='white')
    plt.close(fig)

    drawn_count = total_modelspace_count - len(skipped_log)
    drawn_percentage = (drawn_count / total_modelspace_count) * 100

    print("\n=== TASK D: HONEST FINAL REPORT ===")
    print(f"Total Modelspace Entities: {total_modelspace_count}")
    print("Histogram Breakdown:")
    for k, v in histogram.most_common():
        print(f"  - {k}: {v}")

    print(f"\nINSERT Count: {len(insert_entities)}")
    print(f"Resolved INSERTs: {len(resolved_inserts)}")
    print(f"Unresolved INSERTs: {len(unresolved_inserts)}")

    print("\nSkipped Entities Detail:")
    reason_counter = Counter(item['reason'] for item in skipped_log)
    for reason, count in reason_counter.items():
        print(f"  - {count}x {reason}")

    print(f"\nDrawn Entities : {drawn_count} / {total_modelspace_count}")
    print(f"Drawn Percentage: {drawn_percentage:.5f}% (exact: {drawn_count}/{total_modelspace_count})")

    print("\nExplicit List of Anything Missing From Render:")
    for item in skipped_log:
        print(f"  - [{item['dxftype']}] on layer '{item['layer']}': {item['reason']}")

if __name__ == '__main__':
    run_honest_audit()
