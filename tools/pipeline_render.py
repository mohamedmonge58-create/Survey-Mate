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

def run_pipeline(dwg_path, dxf_out_path, png_out_path, pdf_out_path):
    print("=== STEP 1: DWG to DXF with LibreDWG ===")
    exe_path = r"C:\Monge\survey_mate\tools\libredwg\dwg2dxf.exe"
    if not os.path.exists(exe_path):
        exe_path = "dwg2dxf"

    cmd = [exe_path, "-y", "-o", dxf_out_path, dwg_path]
    print(f"Executing: {' '.join(cmd)}")

    if not os.path.exists(dxf_out_path) or os.path.getsize(dxf_out_path) < 1000:
        res = subprocess.run(cmd, capture_output=True, text=True)
        print(f"Exit code: {res.returncode}")
    else:
        print(f"Using existing converted DXF ({os.path.getsize(dxf_out_path)} bytes)")

    print("\n=== STEP 2: Validate with ezdxf ===")
    doc, auditor = recover.readfile(dxf_out_path)
    print(f"DXF Version: {doc.dxfversion}")
    print(f"Auditor errors found: {len(auditor.errors)}")

    msp = doc.modelspace()
    histogram = Counter(e.dxftype() for e in msp)
    print("Entity Histogram in Modelspace:")
    for dxftype, count in histogram.most_common():
        print(f"  {dxftype.ljust(15)}: {count}")

    print("\n=== STEP 3: Render with Filter Function & MatplotlibBackend ===")
    resolved_blocks = 0
    skipped_blocks = 0
    skipped_dimensions = 0

    valid_block_names = set(b.name for b in doc.blocks)

    def custom_filter(entity):
        nonlocal resolved_blocks, skipped_blocks, skipped_dimensions
        dxftype = entity.dxftype()

        if dxftype == 'INSERT':
            block_name = entity.dxf.name
            if block_name not in valid_block_names:
                skipped_blocks += 1
                return False
            resolved_blocks += 1
            return True

        if dxftype in ('DIMENSION', 'LEADER'):
            try:
                dimstyle_name = entity.dxf.get('dimstyle', None)
                if not dimstyle_name or dimstyle_name not in doc.dimstyles:
                    skipped_dimensions += 1
                    return False
            except Exception:
                skipped_dimensions += 1
                return False
            return True

        return True

    fig = plt.figure(figsize=(16, 12), dpi=300)
    ax = fig.add_axes([0, 0, 1, 1])
    ctx = RenderContext(doc)
    backend = MatplotlibBackend(ax)

    config = Configuration(
        background_policy=BackgroundPolicy.WHITE,
        color_policy=ColorPolicy.BLACK
    )

    frontend = Frontend(ctx, backend, config=config)
    frontend.draw_layout(msp, filter_func=custom_filter)

    backend.finalize()

    print(f"Saving PNG to {png_out_path}...")
    fig.savefig(png_out_path, dpi=300, bbox_inches='tight', facecolor='white')

    print(f"Saving PDF to {pdf_out_path}...")
    fig.savefig(pdf_out_path, format='pdf', bbox_inches='tight', facecolor='white')
    plt.close(fig)

    print("\n=== STEP 4: Honest Summary Report ===")
    print(f"Source DWG File: {dwg_path}")
    print(f"Generated DXF File: {dxf_out_path} ({os.path.getsize(dxf_out_path)} bytes)")
    print(f"PNG Output: {png_out_path} ({os.path.getsize(png_out_path)} bytes)")
    print(f"PDF Output: {pdf_out_path} ({os.path.getsize(pdf_out_path)} bytes)")
    print(f"Resolved Block Inserts: {resolved_blocks}")
    print(f"Skipped Unresolved Xrefs/Blocks: {skipped_blocks}")
    print(f"Skipped Missing Dimstyle Dimensions: {skipped_dimensions}")

if __name__ == '__main__':
    dwg_file = r"C:\Users\HP - Z440\Downloads\GSAT.dwg"
    dxf_file = r"C:\Monge\survey_mate\tools\libredwg\GSAT_real.dxf"
    png_file = r"C:\Monge\survey_mate\.artifacts\533adc23-1fe1-4165-878b-7b92529eeaa4\GSAT_render.png"
    pdf_file = r"C:\Monge\survey_mate\.artifacts\533adc23-1fe1-4165-878b-7b92529eeaa4\GSAT_render.pdf"

    run_pipeline(dwg_file, dxf_file, png_file, pdf_file)
