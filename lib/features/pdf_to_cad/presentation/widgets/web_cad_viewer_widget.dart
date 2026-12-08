import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../../../../core/theme/app_colors.dart';

class WebCadViewerWidget extends StatefulWidget {
  final File dxfFile;
  final String dxfTextContent;
  final Function(Map<String, dynamic> diagnostics)? onDxfLoaded;

  const WebCadViewerWidget({
    super.key,
    required this.dxfFile,
    required this.dxfTextContent,
    this.onDxfLoaded,
  });

  @override
  State<WebCadViewerWidget> createState() => WebCadViewerWidgetState();
}

class WebCadViewerWidgetState extends State<WebCadViewerWidget> {
  WebViewController? _webViewController;
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _initWebView();
  }

  void _initWebView() {
    if (WebViewPlatform.instance == null) return;

    final controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0xFF05080E))
      ..addJavaScriptChannel(
        'OnDxfLoadedChannel',
        onMessageReceived: (JavaScriptMessage message) {
          try {
            final Map<String, dynamic> diagnostics =
                Map<String, dynamic>.from(jsonDecode(message.message) as Map);
            setState(() {
              _isLoading = false;
              if (diagnostics['success'] == false) {
                _errorMessage = diagnostics['error']?.toString();
              }
            });
            widget.onDxfLoaded?.call(diagnostics);
          } catch (e) {
            debugPrint('[WEB_CAD_VIEWER] WebGL message decode notice: $e');
          }
        },
      )
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageFinished: (String url) {
            final String escapedDxf = jsonEncode(widget.dxfTextContent);
            _webViewController?.runJavaScript('loadDxfContent($escapedDxf);');
          },
        ),
      )
      ..loadHtmlString(_buildHtmlData());

    _webViewController = controller;
  }

  void zoomExtents() {
    _webViewController?.runJavaScript('zoomExtents();');
  }

  void setLayerVisibility(String layerName, bool isVisible) {
    _webViewController?.runJavaScript(
      'setLayerVisibility("$layerName", $isVisible);',
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_webViewController == null) {
      return Container(
        color: const Color(0xFF05080E),
        child: const Center(
          child: Text(
            'WebGL CAD Viewer Ready',
            style: TextStyle(color: Color(0xFF00E5FF), fontSize: 12),
          ),
        ),
      );
    }

    return Stack(
      children: [
        WebViewWidget(controller: _webViewController!),

        if (_isLoading)
          Container(
            color: const Color(0xFF05080E),
            child: const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(color: Color(0xFF00E5FF)),
                  SizedBox(height: 14),
                  Text(
                    'جاري تحميل ومعالجة خريطة CAD بواسطة Three.js WebGL...',
                    style: TextStyle(
                      color: Color(0xFF00E5FF),
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),

        if (_errorMessage != null)
          Positioned(
            top: 20,
            left: 20,
            right: 20,
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.error.withOpacity(0.9),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                'خطأ في عرض اللوحة: $_errorMessage',
                style: const TextStyle(color: Colors.white, fontSize: 12),
              ),
            ),
          ),
      ],
    );
  }

  String _buildHtmlData() {
    return '''<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0, maximum-scale=3.0, user-scalable=yes">
  <title>Survey Mate - WebGL CAD Viewer</title>
  <style>
    * { box-sizing: border-box; margin: 0; padding: 0; }
    html, body, #cad-container { width: 100%; height: 100%; overflow: hidden; background-color: #05080E; font-family: monospace; color: #ffffff; }
    #canvas-viewport { width: 100%; height: 100%; display: block; touch-action: none; }
  </style>
  <script>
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
          this.scale = 1.0;
          this.translation = { x: 0, y: 0 };
          this.layers = {};
          this.entities = [];
          this.minBounds = { x: 0, y: 0, z: 0 };
          this.maxBounds = { x: 500, y: 500, z: 0 };

          this.initEvents();
          this.resize();
        }

        initEvents() {
          window.addEventListener('resize', () => this.resize());
          let isPanning = false;
          let lastPoint = { x: 0, y: 0 };

          this.canvas.addEventListener('pointerdown', (e) => {
            isPanning = true;
            lastPoint = { x: e.clientX, y: e.clientY };
          });

          this.canvas.addEventListener('pointermove', (e) => {
            if (!isPanning) return;
            const dx = e.clientX - lastPoint.x;
            const dy = e.clientY - lastPoint.y;
            this.translation.x += dx;
            this.translation.y += dy;
            lastPoint = { x: e.clientX, y: e.clientY };
            this.render();
          });

          window.addEventListener('pointerup', () => { isPanning = false; });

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
          const lines = dxfText.split(/\\r?\\n/).map(l => l.trim());
          this.entities = [];
          this.layers = { '0': { name: '0', color: '#FFFFFF', isVisible: true } };

          let currentSection = '';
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
                if (c === 1) text = v.replace(/\\\\P/g, '\\n').replace(/\\\\[A-Za-z0-9]+;/g, '');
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
  </script>
</head>
<body>
  <div id="cad-container">
    <canvas id="canvas-viewport"></canvas>
  </div>
  <script>
    let cadViewer = null;

    document.addEventListener("DOMContentLoaded", function() {
      const container = document.getElementById('cad-container');
      const canvas = document.getElementById('canvas-viewport');
      if (window.DxfViewerEngine) {
        cadViewer = new window.DxfViewerEngine({
          canvas: canvas,
          container: container,
          backgroundColor: 0x05080E,
        });
      }
    });

    function loadDxfContent(dxfText) {
      if (cadViewer) {
        const result = cadViewer.loadDxf(dxfText);
        if (window.OnDxfLoadedChannel) {
          window.OnDxfLoadedChannel.postMessage(JSON.stringify({
            success: true,
            totalEntities: result.totalEntities || 0,
            layersCount: result.layers ? Object.keys(result.layers).length : 0,
            layers: result.layers || {},
            entityCounts: result.entityCounts || {},
            minBounds: result.minBounds,
            maxBounds: result.maxBounds,
          }));
        }
      }
    }

    function setLayerVisibility(layerName, isVisible) {
      if (cadViewer) {
        cadViewer.setLayerVisibility(layerName, isVisible);
      }
    }

    function zoomExtents() {
      if (cadViewer) {
        cadViewer.zoomExtents();
      }
    }
  </script>
</body>
</html>''';
  }
}
