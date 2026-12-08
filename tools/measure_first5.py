import ezdxf

def main():
    dxf_path = r"C:\Monge\survey_mate\tools\libredwg\GSAT_real.dxf"
    doc = ezdxf.readfile(dxf_path)
    msp = doc.modelspace()
    valid_blocks = set(b.name for b in doc.blocks)

    types = ['POINT', 'TEXT', 'MTEXT', 'LWPOLYLINE', 'CIRCLE', 'INSERT', 'LEADER']
    for t in types:
        ents = [e for e in msp if e.dxftype() == t][:5]
        print(f"=== FIRST {len(ents)} OF TYPE {t} ===")
        for i, e in enumerate(ents, 1):
            h = e.dxf.handle
            layer = e.dxf.layer
            if t == 'POINT':
                loc = e.dxf.location
                print(f"  {i}. Handle: {h} | Layer: {layer} | Loc: ({loc.x:.3f}, {loc.y:.3f}, {loc.z:.3f})")
            elif t == 'TEXT':
                ins = e.dxf.insert
                txt = e.dxf.text
                print(f"  {i}. Handle: {h} | Layer: {layer} | Ins: ({ins.x:.3f}, {ins.y:.3f}, {ins.z:.3f}) | Text: '{txt}'")
            elif t == 'MTEXT':
                ins = e.dxf.insert
                txt = e.text
                print(f"  {i}. Handle: {h} | Layer: {layer} | Ins: ({ins.x:.3f}, {ins.y:.3f}, {ins.z:.3f}) | Text: '{txt}'")
            elif t == 'LWPOLYLINE':
                pts = list(e.get_points('xyb'))
                bulges = [p[2] for p in pts if p[2] != 0.0]
                print(f"  {i}. Handle: {h} | Layer: {layer} | Vertices: {len(pts)} | Bulges: {len(bulges)} | First: ({pts[0][0]:.3f}, {pts[0][1]:.3f})")
            elif t == 'CIRCLE':
                center = e.dxf.center
                r = e.dxf.radius
                print(f"  {i}. Handle: {h} | Layer: {layer} | Center: ({center.x:.3f}, {center.y:.3f}) | Radius: {r:.3f}")
            elif t == 'INSERT':
                ins = e.dxf.insert
                name = e.dxf.name
                is_valid = name in valid_blocks
                print(f"  {i}. Handle: {h} | Layer: {layer} | Insert: ({ins.x:.3f}, {ins.y:.3f}) | Block: '{name}' | Defined: {is_valid}")
            elif t == 'LEADER':
                pts = e.vertices if hasattr(e, 'vertices') else []
                has_dim = getattr(e.dxf, 'dimstyle', None) in doc.dimstyles if hasattr(e.dxf, 'dimstyle') else False
                print(f"  {i}. Handle: {h} | Layer: {layer} | Vertices: {len(pts)} | Dimstyle Valid: {has_dim}")

if __name__ == '__main__':
    main()
