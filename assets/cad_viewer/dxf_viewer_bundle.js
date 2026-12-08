(function(window) {
  'use strict';

  const ACI_PALETTE = {
    1: '#FF0000', 2: '#FFFF00', 3: '#00FF00', 4: '#00FFFF',
    5: '#0000FF', 6: '#FF00FF', 7: '#FFFFFF', 8: '#808080', 9: '#C0C0C0'
  };

  function getAciColor(index) {
    if (index === 7) return '#FFFFFF';
    if (ACI_PALETTE[index]) return ACI_PALETTE[index];
    if (index >= 10 && index <= 249) {
      const hue = ((index - 10) / 10) * 15;
      return 'hsl(' + hue + ', 100%, 50%)';
    }
    return '#FFFFFF';
  }

  class DxfViewerEngine {
    constructor(options) {
      this.canvas = options.canvas;
      this.container = options.container;
      this.ctx = this.canvas.getContext('2d');
      this.backgroundColor = options.backgroundColor || 0x05080E;
      this.autoFit = options.autoFit !== false;

      this.scale = 1.0;
      this.translation = { x: 0, y: 0 };
      this.layers = {};
      this.entities = [];
      this.blocks = {};
      this.minBounds = { x: 0, y: 0, z: 0 };
      this.maxBounds = { x: 500, y: 500, z: 0 };

      this.initEvents();
      this.resize();
    }

    initEvents() {
      window.addEventListener('resize', () => this.resize());
      let isPanning = false;
      let lastPoint = { x: 0, y: 0 };

      this.canvas.addEventListener('mousedown', (e) => {
        isPanning = true;
        lastPoint = { x: e.clientX, y: e.clientY };
      });

      this.canvas.addEventListener('mousemove', (e) => {
        if (!isPanning) return;
        const dx = e.clientX - lastPoint.x;
        const dy = e.clientY - lastPoint.y;
        this.translation.x += dx;
        this.translation.y += dy;
        lastPoint = { x: e.clientX, y: e.clientY };
        this.render();
      });

      window.addEventListener('mouseup', () => { isPanning = false; });

      this.canvas.addEventListener('wheel', (e) => {
        e.preventDefault();
        const factor = e.deltaY < 0 ? 1.2 : 0.8;
        const mouseX = e.clientX;
        const mouseY = e.clientY;

        this.translation.x = mouseX - (mouseX - this.translation.x) * factor;
        this.translation.y = mouseY - (mouseY - this.translation.y) * factor;
        this.scale *= factor;
        this.render();
      }, { passive: false });
    }

    resize() {
      if (!this.container || !this.canvas) return;
      this.canvas.width = this.container.clientWidth || window.innerWidth;
      this.canvas.height = this.container.clientHeight || window.innerHeight;
      this.render();
    }

    loadDxf(dxfText) {
      const lines = dxfText.split(/\r?\n/).map(l => l.trim());
      this.entities = [];
      this.layers = { '0': { name: '0', color: '#FFFFFF', isVisible: true } };
      this.blocks = {};

      let currentSection = '';
      let currentTable = '';
      let entityCounts = {};
      let minX = Infinity, minY = Infinity, maxX = -Infinity, maxY = -Infinity;

      for (let i = 0; i < lines.length - 1; i += 2) {
        const code = parseInt(lines[i], 10);
        const val = lines[i + 1];

        if (code === 0 && val === 'SECTION') {
          if (i + 3 < lines.length && parseInt(lines[i + 2], 10) === 2) {
            currentSection = lines[i + 3].toUpperCase();
          }
          continue;
        }

        if (currentSection === 'TABLES' && code === 0 && val === 'LAYER') {
          let layerName = '0';
          let aciColor = 7;
          for (let j = i + 2; j < lines.length - 1; j += 2) {
            const c = parseInt(lines[j], 10);
            const v = lines[j + 1];
            if (c === 0) break;
            if (c === 2) layerName = v;
            if (c === 62) aciColor = Math.abs(parseInt(v, 10) || 7);
          }
          this.layers[layerName] = {
            name: layerName,
            color: getAciColor(aciColor),
            isVisible: true
          };
          continue;
        }

        if (currentSection === 'ENTITIES' && code === 0) {
          const type = val.toUpperCase();
          if (type === 'ENDSEC') continue;

          entityCounts[type] = (entityCounts[type] || 0) + 1;

          let layer = '0';
          let aci = 7;
          let pts = [];
          let text = '';
          let radius = 0;

          for (let j = i + 2; j < lines.length - 1; j += 2) {
            const c = parseInt(lines[j], 10);
            const v = lines[j + 1];
            if (c === 0) break;
            if (c === 8) layer = v;
            if (c === 62) aci = Math.abs(parseInt(v, 10) || 7);
            if (c === 1) text = v.replace(/\\P/g, '\n').replace(/\\[A-Za-z0-9]+;/g, '');
            if (c === 40) radius = parseFloat(v) || 0;
            if (c === 10) pts.push({ x: parseFloat(v) || 0, y: 0 });
            if (c === 20 && pts.length > 0) pts[pts.length - 1].y = parseFloat(v) || 0;
          }

          pts.forEach(p => {
            if (p.x < minX) minX = p.x;
            if (p.x > maxX) maxX = p.x;
            if (p.y < minY) minY = p.y;
            if (p.y > maxY) maxY = p.y;
          });

          this.entities.push({
            type: type,
            layer: layer,
            color: getAciColor(aci),
            pts: pts,
            text: text,
            radius: radius
          });
        }
      }

      if (minX === Infinity) { minX = 0; maxX = 500; minY = 0; maxY = 500; }
      this.minBounds = { x: minX, y: minY, z: 0 };
      this.maxBounds = { x: maxX, y: maxY, z: 0 };

      this.zoomExtents();
      return {
        totalEntities: this.entities.length,
        layers: this.layers,
        entityCounts: entityCounts,
        minBounds: this.minBounds,
        maxBounds: this.maxBounds,
      };
    }

    setLayerVisibility(layerName, isVisible) {
      if (this.layers[layerName]) {
        this.layers[layerName].isVisible = isVisible;
        this.render();
      }
    }

    zoomExtents() {
      const rangeX = Math.max(1, this.maxBounds.x - this.minBounds.x);
      const rangeY = Math.max(1, this.maxBounds.y - this.minBounds.y);

      const availW = this.canvas.width * 0.9;
      const availH = this.canvas.height * 0.9;

      this.scale = Math.min(availW / rangeX, availH / rangeY);

      const drawingW = rangeX * this.scale;
      const drawingH = rangeY * this.scale;

      this.translation.x = (this.canvas.width - drawingW) / 2 - this.minBounds.x * this.scale;
      this.translation.y = (this.canvas.height + drawingH) / 2 + this.minBounds.y * this.scale;

      this.render();
    }

    render() {
      if (!this.ctx) return;
      this.ctx.fillStyle = '#05080E';
      this.ctx.fillRect(0, 0, this.canvas.width, this.canvas.height);

      this.entities.forEach(entity => {
        const layer = this.layers[entity.layer];
        if (layer && !layer.isVisible) return;

        this.ctx.strokeStyle = entity.color || '#FFFFFF';
        this.ctx.fillStyle = entity.color || '#FFFFFF';
        this.ctx.lineWidth = 0.8;

        const mapped = entity.pts.map(p => ({
          x: this.translation.x + p.x * this.scale,
          y: this.translation.y - p.y * this.scale
        }));

        if ((entity.type === 'LINE' || entity.type === 'LWPOLYLINE' || entity.type === 'POLYLINE') && mapped.length >= 2) {
          this.ctx.beginPath();
          this.ctx.moveTo(mapped[0].x, mapped[0].y);
          for (let k = 1; k < mapped.length; k++) {
            this.ctx.lineTo(mapped[k].x, mapped[k].y);
          }
          this.ctx.stroke();
        } else if (entity.type === 'CIRCLE' && mapped.length >= 1) {
          const rPx = Math.max(1, entity.radius * this.scale);
          this.ctx.beginPath();
          this.ctx.arc(mapped[0].x, mapped[0].y, rPx, 0, 2 * Math.PI);
          this.ctx.stroke();
        } else if (entity.type === 'POINT' && mapped.length >= 1) {
          this.ctx.beginPath();
          this.ctx.arc(mapped[0].x, mapped[0].y, 2, 0, 2 * Math.PI);
          this.ctx.fill();
        } else if ((entity.type === 'TEXT' || entity.type === 'MTEXT') && mapped.length >= 1) {
          const fontPx = Math.max(8, entity.radius * this.scale || 10);
          if (fontPx >= 6) {
            this.ctx.font = 'bold ' + Math.min(24, fontPx) + 'px monospace';
            this.ctx.fillText(entity.text, mapped[0].x, mapped[0].y);
          }
        }
      });
    }
  }

  window.DxfViewerEngine = DxfViewerEngine;
})(window);
