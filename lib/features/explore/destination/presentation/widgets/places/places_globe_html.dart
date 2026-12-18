const String _head = r'''<!DOCTYPE html>
<html>
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1,maximum-scale=1,user-scalable=no">
<style>
:root { --s: 50px; }
html, body {
  margin: 0;
  padding: 0;
  width: 100%;
  height: 100%;
  overflow: hidden;
  touch-action: none;
  -webkit-user-select: none;
  user-select: none;
  -webkit-tap-highlight-color: transparent;
  background:
    radial-gradient(circle at 88% -4%, rgba(0, 122, 140, 0.16), rgba(0, 122, 140, 0) 42%),
    radial-gradient(circle at -8% 90%, rgba(56, 163, 216, 0.14), rgba(56, 163, 216, 0) 44%),
    linear-gradient(#F6F6F6, #DCEEF1);
}
#stage { position: fixed; top: 0; left: 0; right: 0; bottom: 0; overflow: hidden; }
#stage canvas { touch-action: none; }

.pin {
  position: absolute;
  left: 0;
  top: 0;
  width: var(--s);
  height: var(--s);
  margin-left: calc(var(--s) / -2);
  margin-top: calc(var(--s) / -2);
  visibility: hidden;
  opacity: 0;
  pointer-events: none;
  will-change: transform, opacity;
}
.pin .ring {
  position: absolute;
  left: 0; top: 0; right: 0; bottom: 0;
  box-sizing: border-box;
  padding: 3px;
  border-radius: 50%;
  background: var(--c);
  box-shadow: 0 4px 12px rgba(0, 0, 0, 0.30);
}
.pin .in {
  width: 100%;
  height: 100%;
  box-sizing: border-box;
  padding: 2px;
  border-radius: 50%;
  background: #ffffff;
}
.pin .ph {
  position: relative;
  width: 100%;
  height: 100%;
  border-radius: 50%;
  overflow: hidden;
  background: linear-gradient(135deg, var(--c), #ffffff);
}
.pin img {
  position: absolute;
  left: 0; top: 0;
  width: 100%;
  height: 100%;
  object-fit: cover;
  border-radius: 50%;
  opacity: 0;
  transition: opacity 0.35s;
}
.pin img.ok { opacity: 1; }
.pin.sel .ring {
  box-shadow: 0 0 0 4px rgba(255, 255, 255, 0.95), 0 8px 20px rgba(0, 0, 0, 0.38);
}
.pin::after {
  content: '';
  position: absolute;
  left: -5px; top: -5px; right: -5px; bottom: -5px;
  box-sizing: border-box;
  border-radius: 50%;
  border: 3px solid var(--c);
  opacity: 0;
  pointer-events: none;
}
.pin.sel::after { animation: pulse 1.6s ease-out infinite; }
@keyframes pulse {
  0% { transform: scale(0.92); opacity: 0.85; }
  100% { transform: scale(1.7); opacity: 0; }
}
</style>
</head>
<body>
<div id="stage"></div>
''';

const String _app = r'''
(function () {
  'use strict';

  var DEG = Math.PI / 180;
  var TAU = Math.PI * 2;
  var R = 1;
  var INDONESIA = { lat: -2.5, lon: 118 };
  var ZOOM = { rest: 0.86, close: 0.5, min: 0.3, max: 1.7 };
  var SIZE = 50;
  var GAP = 12;
  var STEM = 12;

  var ready = false;
  var active = true;
  var autoRotate = true;
  var linesOn = true;
  var uiScale = 1;

  function send(type, payload) {
    try {
      var data = payload || {};
      data.type = type;
      UlinBridge.postMessage(JSON.stringify(data));
    } catch (e) {}
  }

  function clamp(v, lo, hi) { return Math.max(lo, Math.min(hi, v)); }
  function lerp(a, b, t) { return a + (b - a) * t; }
  function smooth(a, b, x) {
    var t = clamp((x - a) / (b - a), 0, 1);
    return t * t * (3 - 2 * t);
  }

  function wrapPi(x) {
    var t = (x + Math.PI) % TAU;
    if (t < 0) t += TAU;
    return t - Math.PI;
  }

  function easeInOut(t) {
    return t < 0.5 ? 4 * t * t * t : 1 - Math.pow(-2 * t + 2, 3) / 2;
  }

  function ll(lat, lon, r) {
    var phi = (90 - lat) * DEG;
    var theta = (lon + 180) * DEG;
    return new THREE.Vector3(
      -r * Math.sin(phi) * Math.cos(theta),
      r * Math.cos(phi),
      r * Math.sin(phi) * Math.sin(theta)
    );
  }

  function targetFor(lat, lon) {
    var phi = (90 - lat) * DEG;
    var theta = (lon + 180) * DEG;
    var x = -Math.sin(phi) * Math.cos(theta);
    var z = Math.sin(phi) * Math.sin(theta);
    return { a: Math.atan2(-x, z), b: lat * DEG };
  }

  window.addEventListener('error', function (e) {
    if (!ready) send('error', { message: String(e && e.message ? e.message : e) });
  });

  var stage = document.getElementById('stage');
  var renderer;

  try {
    renderer = new THREE.WebGLRenderer({ antialias: true, alpha: true });
  } catch (err) {
    send('error', { message: 'WebGL is not available on this device.' });
    return;
  }

  renderer.setClearColor(0x000000, 0);
  var canvas = renderer.domElement;
  canvas.style.position = 'absolute';
  canvas.style.left = '0';
  canvas.style.top = '0';
  canvas.style.zIndex = '1';
  stage.appendChild(canvas);

  var overlay = document.createElement('canvas');
  overlay.style.cssText = 'position:absolute;left:0;top:0;pointer-events:none;z-index:5;';
  stage.appendChild(overlay);
  var octx = overlay.getContext('2d');

  var pinsLayer = document.createElement('div');
  pinsLayer.style.cssText = 'position:absolute;left:0;top:0;width:100%;height:100%;pointer-events:none;z-index:6;overflow:hidden;';
  stage.appendChild(pinsLayer);

  function setSizeVar() {
    document.documentElement.style.setProperty('--s', (SIZE * uiScale) + 'px');
  }

  setSizeVar();

  var scene = new THREE.Scene();
  var camera = new THREE.PerspectiveCamera(35, 1, 0.1, 100);
  var tilt = new THREE.Group();
  var spin = new THREE.Group();
  tilt.add(spin);
  scene.add(tilt);

  var tmpV = new THREE.Vector3();
  var tmpN = new THREE.Vector3();
  var tmpC = new THREE.Vector3();
  var tmpP = new THREE.Vector3();

  var GLOBE_VERT = [
    'varying vec2 vUv;',
    'varying vec3 vN;',
    'void main() {',
    '  vUv = uv;',
    '  vN = normalize(normalMatrix * normal);',
    '  gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.0);',
    '}'
  ].join('\n');

  var GLOBE_FRAG = [
    'uniform sampler2D map;',
    'varying vec2 vUv;',
    'varying vec3 vN;',
    'void main() {',
    '  vec3 base = texture2D(map, vUv).rgb;',
    '  vec3 n = normalize(vN);',
    '  float lit = clamp(dot(n, normalize(vec3(-0.35, 0.5, 1.0))), 0.0, 1.0);',
    '  vec3 col = base * (0.80 + 0.20 * lit);',
    '  float rim = 1.0 - clamp(n.z, 0.0, 1.0);',
    '  col = mix(col, vec3(0.0, 0.478, 0.549), pow(rim, 2.4) * 0.5);',
    '  gl_FragColor = vec4(col, 1.0);',
    '}'
  ].join('\n');

  var globeMat = new THREE.ShaderMaterial({
    uniforms: { map: { value: null } },
    vertexShader: GLOBE_VERT,
    fragmentShader: GLOBE_FRAG
  });

  var globe = new THREE.Mesh(new THREE.SphereGeometry(R, 72, 48), globeMat);
  spin.add(globe);

  var atmosphere = new THREE.Mesh(
    new THREE.SphereGeometry(R * 1.13, 64, 48),
    new THREE.ShaderMaterial({
      vertexShader: [
        'varying vec3 vN;',
        'void main() {',
        '  vN = normalize(normalMatrix * normal);',
        '  gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.0);',
        '}'
      ].join('\n'),
      fragmentShader: [
        'varying vec3 vN;',
        'void main() {',
        '  float i = pow(max(0.0, 0.72 - dot(vN, vec3(0.0, 0.0, 1.0))), 3.0);',
        '  gl_FragColor = vec4(0.0, 0.52, 0.6, clamp(i * 0.9, 0.0, 0.5));',
        '}'
      ].join('\n'),
      side: THREE.BackSide,
      transparent: true,
      depthWrite: false
    })
  );
  atmosphere.renderOrder = 1;
  scene.add(atmosphere);

  var cloudMat = new THREE.ShaderMaterial({
    uniforms: { uTime: { value: 0 } },
    vertexShader: [
      'varying vec3 vP;',
      'varying vec3 vN;',
      'void main() {',
      '  vP = position;',
      '  vN = normalize(normalMatrix * normal);',
      '  gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.0);',
      '}'
    ].join('\n'),
    fragmentShader: [
      'uniform float uTime;',
      'varying vec3 vP;',
      'varying vec3 vN;',
      'float hash(vec3 p) {',
      '  p = fract(p * 0.3183099 + 0.1);',
      '  p *= 17.0;',
      '  return fract(p.x * p.y * p.z * (p.x + p.y + p.z));',
      '}',
      'float noise(vec3 x) {',
      '  vec3 i = floor(x);',
      '  vec3 f = fract(x);',
      '  f = f * f * (3.0 - 2.0 * f);',
      '  return mix(',
      '    mix(mix(hash(i + vec3(0.0, 0.0, 0.0)), hash(i + vec3(1.0, 0.0, 0.0)), f.x),',
      '        mix(hash(i + vec3(0.0, 1.0, 0.0)), hash(i + vec3(1.0, 1.0, 0.0)), f.x), f.y),',
      '    mix(mix(hash(i + vec3(0.0, 0.0, 1.0)), hash(i + vec3(1.0, 0.0, 1.0)), f.x),',
      '        mix(hash(i + vec3(0.0, 1.0, 1.0)), hash(i + vec3(1.0, 1.0, 1.0)), f.x), f.y),',
      '    f.z);',
      '}',
      'float fbm(vec3 p) {',
      '  float v = 0.0;',
      '  float a = 0.5;',
      '  for (int i = 0; i < 4; i++) {',
      '    v += a * noise(p);',
      '    p *= 2.03;',
      '    a *= 0.5;',
      '  }',
      '  return v;',
      '}',
      'void main() {',
      '  vec3 n = normalize(vN);',
      '  float c = fbm(vP * 2.3 + vec3(0.0, uTime * 0.015, 0.0));',
      '  float a = smoothstep(0.55, 0.80, c) * 0.55;',
      '  a *= smoothstep(0.0, 0.3, n.z);',
      '  gl_FragColor = vec4(vec3(1.0), a);',
      '}'
    ].join('\n'),
    transparent: true,
    depthWrite: false
  });
  var clouds = new THREE.Mesh(new THREE.SphereGeometry(R * 1.035, 64, 48), cloudMat);
  clouds.renderOrder = 4;
  spin.add(clouds);

  var home = targetFor(INDONESIA.lat, INDONESIA.lon);
  var view = { a: home.a + 1.9, b: 0.35, zoom: 2.6 };
  var anim = null;
  var fit = 6;
  var velA = 0;
  var velB = 0;
  var lastInteraction = performance.now();

  function sizeOverlay(w, h) {
    var dpr = Math.min(window.devicePixelRatio || 1, 2);
    overlay.width = Math.round(w * dpr);
    overlay.height = Math.round(h * dpr);
    overlay.style.width = w + 'px';
    overlay.style.height = h + 'px';
    octx.setTransform(dpr, 0, 0, dpr, 0, 0);
  }

  function resize() {
    var w = stage.clientWidth || window.innerWidth;
    var h = stage.clientHeight || window.innerHeight;
    if (!w || !h) return;
    renderer.setSize(w, h);
    sizeOverlay(w, h);
    camera.aspect = w / h;
    camera.updateProjectionMatrix();
    var half = Math.tan(camera.fov * DEG / 2);
    fit = (R * 1.08) / (half * Math.min(camera.aspect, 1));
  }

  function setQuality(level) {
    var dpr = window.devicePixelRatio || 1;
    var ratio = level === 'low' ? 1 : (level === 'high' ? Math.min(dpr, 2) : Math.min(dpr, 1.5));
    renderer.setPixelRatio(ratio);
    clouds.visible = level !== 'low';
    resize();
  }

  function applyView() {
    spin.rotation.y = view.a;
    tilt.rotation.x = view.b;
    camera.position.set(0, 0, fit * view.zoom);
    camera.lookAt(0, 0, 0);
  }

  function flyTo(a, b, zoom, ms) {
    anim = {
      t0: performance.now(),
      dur: ms,
      from: { a: view.a, b: view.b, zoom: view.zoom },
      to: { a: view.a + wrapPi(a - view.a), b: clamp(b, -1.25, 1.25), zoom: clamp(zoom, ZOOM.min, 3) }
    };
    velA = 0;
    velB = 0;
  }

  var pins = {};
  var order = [];
  var edges = [];
  var selectedId = null;

  function disposePin(p) {
    if (p.el.parentNode) p.el.parentNode.removeChild(p.el);
  }

  function clearEdges() {
    edges.forEach(function (e) {
      spin.remove(e.line);
      e.line.geometry.dispose();
      e.mat.dispose();
    });
    edges = [];
  }

  function clearPins() {
    clearEdges();
    order.forEach(disposePin);
    pins = {};
    order = [];
  }

  function makePin(item, index, now) {
    var el = document.createElement('div');
    el.className = 'pin';
    el.style.setProperty('--c', item.color);
    el.style.zIndex = String(100 + Math.round((item.rating || 0) * 10));
    el.innerHTML = '<div class="ring"><div class="in"><div class="ph"><img alt="" decoding="async"></div></div></div>';
    pinsLayer.appendChild(el);

    var normal = ll(item.lat, item.lng, 1).normalize();

    return {
      id: item.id,
      lat: item.lat,
      lng: item.lng,
      color: item.color,
      rating: item.rating || 0,
      normal: normal,
      surface: normal.clone().multiplyScalar(1.003),
      el: el,
      img: el.querySelector('img'),
      visible: true,
      show: false,
      wasShown: false,
      hidden: true,
      sel: false,
      k: 0,
      facing: 0,
      sx: 0,
      sy: 0,
      tx: 0,
      ty: 0,
      ox: 0,
      oy: 0,
      px: 0,
      py: 0,
      seed: index * 2.39996,
      birth: now + 700 + index * 90
    };
  }

  function refreshSelection() {
    order.forEach(function (p) {
      var on = p.id === selectedId;
      if (on !== p.sel) {
        p.sel = on;
        p.el.classList.toggle('sel', on);
        p.el.style.zIndex = on ? '1000' : String(100 + Math.round(p.rating * 10));
      }
    });
  }

  function addEdge(a, b, ang) {
    var segs = 40;
    var pos = new Float32Array((segs + 1) * 3);
    var ts = new Float32Array(segs + 1);
    var lift = 0.03 + 0.2 * ang;
    var s = Math.sin(ang);

    for (var i = 0; i <= segs; i++) {
      var t = i / segs;
      var w1 = s < 1e-4 ? 1 - t : Math.sin((1 - t) * ang) / s;
      var w2 = s < 1e-4 ? t : Math.sin(t * ang) / s;
      tmpP.copy(a.normal).multiplyScalar(w1).addScaledVector(b.normal, w2).normalize();
      var h = 1.035 + lift * Math.sin(Math.PI * t);
      pos[i * 3] = tmpP.x * h;
      pos[i * 3 + 1] = tmpP.y * h;
      pos[i * 3 + 2] = tmpP.z * h;
      ts[i] = t;
    }

    var geo = new THREE.BufferGeometry();
    geo.setAttribute('position', new THREE.BufferAttribute(pos, 3));
    geo.setAttribute('aT', new THREE.BufferAttribute(ts, 1));

    var mat = new THREE.ShaderMaterial({
      uniforms: {
        uColor: { value: new THREE.Color(0x007a8c) },
        uAlpha: { value: 0 },
        uTime: { value: 0 },
        uFlow: { value: 0 }
      },
      vertexShader: [
        'attribute float aT;',
        'varying float vT;',
        'varying float vFace;',
        'void main() {',
        '  vT = aT;',
        '  vFace = normalize(normalMatrix * normalize(position)).z;',
        '  gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.0);',
        '}'
      ].join('\n'),
      fragmentShader: [
        'uniform vec3 uColor;',
        'uniform float uAlpha;',
        'uniform float uTime;',
        'uniform float uFlow;',
        'varying float vT;',
        'varying float vFace;',
        'void main() {',
        '  float flow = 0.5 + 0.5 * sin((vT * 6.0 - uTime * 1.2) * 3.14159265);',
        '  float pulse = mix(0.6, 0.6 + 0.4 * flow, uFlow);',
        '  float a = uAlpha * pulse * smoothstep(-0.05, 0.2, vFace);',
        '  gl_FragColor = vec4(uColor, a);',
        '}'
      ].join('\n'),
      transparent: true,
      depthWrite: false
    });

    var line = new THREE.Line(geo, mat);
    line.renderOrder = 6;
    line.frustumCulled = false;
    spin.add(line);

    edges.push({ a: a, b: b, line: line, mat: mat, alpha: 0 });
  }

  function buildEdges() {
    clearEdges();
    if (order.length < 2) return;

    var seen = {};

    order.forEach(function (p) {
      var list = [];

      order.forEach(function (q) {
        if (q !== p) list.push({ q: q, d: p.normal.angleTo(q.normal) });
      });

      list.sort(function (x, y) { return x.d - y.d; });

      for (var k = 0; k < Math.min(2, list.length); k++) {
        var q = list[k].q;
        var key = p.id < q.id ? p.id + '|' + q.id : q.id + '|' + p.id;
        if (seen[key]) continue;
        seen[key] = true;
        addEdge(p, q, list[k].d);
      }
    });
  }

  function focusPin(id) {
    var p = pins[id];
    if (!p) return;
    var t = targetFor(p.lat, p.lng);
    flyTo(t.a, t.b - 0.1, Math.min(view.zoom, ZOOM.close + 0.2), 900);
  }

  function pickPin(x, y) {
    var r = (SIZE * uiScale) / 2 + 6;
    var best = null;
    var bestScore = 1e9;

    for (var i = 0; i < order.length; i++) {
      var p = order[i];
      if (!p.show || p.k < 0.5) continue;

      var dm = Math.sqrt((x - p.px) * (x - p.px) + (y - p.py) * (y - p.py));
      var dp = Math.sqrt((x - p.sx) * (x - p.sx) + (y - p.sy) * (y - p.sy));
      var score = 1e9;

      if (dm < r) score = dm;
      else if (dp < 14 * uiScale) score = dp + 40;

      if (score < bestScore) {
        best = p;
        bestScore = score;
      }
    }

    return best ? best.id : null;
  }

  function handleTap(x, y) {
    var rect = canvas.getBoundingClientRect();
    var id = pickPin(x - rect.left, y - rect.top);

    if (id) {
      selectedId = id;
      refreshSelection();
      focusPin(id);
      send('pin', { id: id });
    } else if (selectedId) {
      selectedId = null;
      refreshSelection();
      send('deselect');
    }
  }

  var pointers = {};
  var pointerCount = 0;
  var moved = 0;
  var lastMoveT = 0;
  var pinch = null;

  function pinchDistance() {
    var ids = Object.keys(pointers);
    if (ids.length < 2) return 0;
    var a = pointers[ids[0]];
    var b = pointers[ids[1]];
    return Math.hypot(a.x - b.x, a.y - b.y);
  }

  canvas.addEventListener('pointerdown', function (e) {
    try { canvas.setPointerCapture(e.pointerId); } catch (err) {}
    pointers[e.pointerId] = { x: e.clientX, y: e.clientY };
    pointerCount = Object.keys(pointers).length;
    anim = null;
    velA = 0;
    velB = 0;
    lastInteraction = performance.now();

    if (pointerCount === 1) {
      moved = 0;
      lastMoveT = performance.now();
    } else if (pointerCount === 2) {
      pinch = { dist: pinchDistance(), zoom: view.zoom };
      moved = 99;
    }
  });

  canvas.addEventListener('pointermove', function (e) {
    var p = pointers[e.pointerId];
    if (!p) return;

    var dx = e.clientX - p.x;
    var dy = e.clientY - p.y;
    p.x = e.clientX;
    p.y = e.clientY;
    lastInteraction = performance.now();

    if (pointerCount === 1) {
      moved += Math.abs(dx) + Math.abs(dy);

      var k = 0.0052 * clamp(view.zoom, 0.3, 1.2);
      view.a += dx * k;
      view.b = clamp(view.b + dy * k, -1.25, 1.25);

      var now = performance.now();
      var dt = Math.max(0.008, (now - lastMoveT) / 1000);
      lastMoveT = now;
      velA = clamp(velA * 0.5 + (dx * k / dt) * 0.5, -4, 4);
      velB = clamp(velB * 0.5 + (dy * k / dt) * 0.5, -4, 4);
    } else if (pointerCount >= 2 && pinch) {
      var d = pinchDistance();
      if (d > 0) view.zoom = clamp(pinch.zoom * (pinch.dist / d), ZOOM.min, ZOOM.max);
    }
  });

  function endPointer(e, cancelled) {
    if (!pointers[e.pointerId]) return;

    var wasSingle = pointerCount === 1;
    delete pointers[e.pointerId];
    pointerCount = Object.keys(pointers).length;
    lastInteraction = performance.now();

    if (pointerCount < 2) pinch = null;
    if (pointerCount === 1) moved = 99;

    if (wasSingle && !cancelled && moved < 8) {
      velA = 0;
      velB = 0;
      handleTap(e.clientX, e.clientY);
    } else if (pointerCount === 0 && performance.now() - lastMoveT > 90) {
      velA = 0;
      velB = 0;
    }
  }

  canvas.addEventListener('pointerup', function (e) { endPointer(e, false); });
  canvas.addEventListener('pointercancel', function (e) { endPointer(e, true); });

  function drawOverlay(now) {
    var W = stage.clientWidth || 1;
    var H = stage.clientHeight || 1;
    var i;
    var p;
    var a;

    octx.clearRect(0, 0, W, H);
    octx.lineCap = 'round';

    for (i = 0; i < order.length; i++) {
      p = order[i];
      if (!p.visible) continue;
      a = p.k * smooth(0.1, 0.32, p.facing);
      if (a < 0.02) continue;

      octx.globalAlpha = a * 0.95;
      octx.beginPath();
      octx.moveTo(p.px, p.py);
      octx.lineTo(p.sx, p.sy);
      octx.strokeStyle = '#ffffff';
      octx.lineWidth = (p.sel ? 5 : 4) * uiScale;
      octx.stroke();
      octx.strokeStyle = p.color;
      octx.lineWidth = (p.sel ? 2.6 : 2) * uiScale;
      octx.stroke();
    }

    for (i = 0; i < order.length; i++) {
      p = order[i];
      var face = smooth(0.1, 0.32, p.facing);

      if (p.visible) {
        a = p.k * face;
        if (a < 0.02) continue;

        octx.globalAlpha = a;
        octx.beginPath();
        octx.arc(p.sx, p.sy, 6 * uiScale, 0, TAU);
        octx.fillStyle = '#ffffff';
        octx.fill();
        octx.beginPath();
        octx.arc(p.sx, p.sy, 4 * uiScale, 0, TAU);
        octx.fillStyle = p.color;
        octx.fill();
      } else {
        if (face < 0.05 || now < p.birth) continue;
        if (p.sx < 0 || p.sx > W || p.sy < 0 || p.sy > H) continue;

        octx.globalAlpha = 0.4 * face;
        octx.beginPath();
        octx.arc(p.sx, p.sy, 3 * uiScale, 0, TAU);
        octx.fillStyle = '#5b7f86';
        octx.fill();
      }
    }

    octx.globalAlpha = 1;
  }

  function layoutMarkers(now, dt) {
    var W = stage.clientWidth || 1;
    var H = stage.clientHeight || 1;
    var size = SIZE * uiScale;
    var r = size / 2;
    var minD = size + GAP * uiScale;
    var stem = STEM * uiScale;
    var edgeM = r + 6;
    var follow = 1 - Math.pow(0.0008, dt);
    var keep = Math.pow(0.965, dt * 60);

    camera.updateMatrixWorld(true);
    scene.updateMatrixWorld(true);

    var list = [];
    var i;
    var j;
    var p;

    for (i = 0; i < order.length; i++) {
      p = order[i];

      tmpV.copy(p.surface).applyMatrix4(spin.matrixWorld);
      tmpN.copy(p.normal).transformDirection(spin.matrixWorld);
      tmpC.copy(camera.position).sub(tmpV).normalize();
      p.facing = tmpN.dot(tmpC);
      tmpP.copy(tmpV).project(camera);
      p.sx = (tmpP.x * 0.5 + 0.5) * W;
      p.sy = (-tmpP.y * 0.5 + 0.5) * H;

      var inView = p.sx > -r && p.sx < W + r && p.sy > -r && p.sy < H + r;
      p.show = p.visible && now >= p.birth && p.facing > 0.12 && inView;

      if (p.show) {
        if (!p.wasShown) {
          p.ox = 0;
          p.oy = 0;
        }
        p.tx = p.sx;
        p.ty = p.sy - (r + stem);
        list.push(p);
      } else {
        p.ox = 0;
        p.oy = 0;
      }

      p.wasShown = p.show;
    }

    var n = list.length;

    for (i = 0; i < n; i++) {
      list[i].ox *= keep;
      list[i].oy *= keep;
    }

    for (var it = 0; it < 6; it++) {
      for (i = 0; i < n; i++) {
        var a = list[i];

        for (j = i + 1; j < n; j++) {
          var b = list[j];
          var dx = (a.tx + a.ox) - (b.tx + b.ox);
          var dy = (a.ty + a.oy) - (b.ty + b.oy);
          var d = Math.sqrt(dx * dx + dy * dy);
          if (d >= minD) continue;

          var ux;
          var uy;

          if (d < 0.01) {
            var ang = a.seed - b.seed;
            ux = Math.cos(ang);
            uy = Math.sin(ang);
            d = 0;
          } else {
            ux = dx / d;
            uy = dy / d;
          }

          var push = minD - d;
          var wa = a.id === selectedId ? 0 : 1;
          var wb = b.id === selectedId ? 0 : 1;
          var tot = wa + wb;
          if (tot === 0) continue;

          a.ox += ux * push * wa / tot;
          a.oy += uy * push * wa / tot;
          b.ox -= ux * push * wb / tot;
          b.oy -= uy * push * wb / tot;
        }
      }

      for (i = 0; i < n; i++) {
        p = list[i];
        p.ox = clamp(p.tx + p.ox, edgeM, W - edgeM) - p.tx;
        p.oy = clamp(p.ty + p.oy, edgeM, H - edgeM) - p.ty;
      }
    }

    for (i = 0; i < n; i++) {
      p = list[i];
      p.px = p.tx + p.ox;
      p.py = p.ty + p.oy;
    }

    for (i = 0; i < order.length; i++) {
      p = order[i];

      p.k += ((p.show ? 1 : 0) - p.k) * follow;

      var op = p.k * smooth(0.1, 0.32, p.facing);

      if (op < 0.01) {
        if (!p.hidden) {
          p.el.style.visibility = 'hidden';
          p.el.style.opacity = '0';
          p.hidden = true;
        }
        continue;
      }

      if (p.hidden) {
        p.el.style.visibility = 'visible';
        p.hidden = false;
      }

      var sc = 0.6 + 0.4 * Math.min(p.k, 1);

      p.el.style.transform =
        'translate3d(' + p.px.toFixed(1) + 'px,' + p.py.toFixed(1) + 'px,0) scale(' + sc.toFixed(3) + ')';
      p.el.style.opacity = op.toFixed(3);
    }

    var sel = selectedId ? pins[selectedId] : null;

    for (i = 0; i < edges.length; i++) {
      var e = edges[i];
      var both = e.a.visible && e.b.visible && linesOn;
      var hot = !!sel && (e.a === sel || e.b === sel);
      var target = both ? (hot ? 0.85 : 0.22) : 0;

      e.alpha += (target - e.alpha) * follow;
      e.mat.uniforms.uAlpha.value = e.alpha;
      e.mat.uniforms.uTime.value = now / 1000;
      e.mat.uniforms.uFlow.value = hot ? 1 : 0.35;

      if (hot) e.mat.uniforms.uColor.value.set(sel.color);
      else e.mat.uniforms.uColor.value.set(0x007a8c);
    }

    drawOverlay(now);
  }

  var raf = 0;
  var lastT = performance.now();

  function update(now, dt) {
    if (anim) {
      var t = clamp((now - anim.t0) / anim.dur, 0, 1);
      var e = easeInOut(t);
      view.a = anim.from.a + (anim.to.a - anim.from.a) * e;
      view.b = anim.from.b + (anim.to.b - anim.from.b) * e;
      view.zoom = anim.from.zoom + (anim.to.zoom - anim.from.zoom) * e;
      if (t >= 1) anim = null;
    } else if (pointerCount === 0) {
      if (Math.abs(velA) > 0.0005 || Math.abs(velB) > 0.0005) {
        view.a += velA * dt;
        view.b = clamp(view.b + velB * dt, -1.25, 1.25);
        var decay = Math.pow(0.03, dt);
        velA *= decay;
        velB *= decay;
      } else if (autoRotate && selectedId === null && now - lastInteraction > 3200) {
        view.a += 0.035 * dt;
      }
    }

    clouds.rotation.y += 0.012 * dt;
    cloudMat.uniforms.uTime.value = now / 1000;

    applyView();
    layoutMarkers(now, dt);
  }

  function frame(now) {
    raf = 0;
    if (!active) return;
    var dt = Math.min(0.05, (now - lastT) / 1000);
    lastT = now;
    update(now, dt);
    renderer.render(scene, camera);
    raf = requestAnimationFrame(frame);
  }

  function start() {
    if (!raf && active) {
      lastT = performance.now();
      raf = requestAnimationFrame(frame);
    }
  }

  window.ulin = {
    setUiScale: function (value) {
      uiScale = clamp(value, 0.7, 1.6);
      setSizeVar();
    },

    setPins: function (list) {
      clearPins();
      selectedId = null;
      var now = performance.now();

      list.forEach(function (item, index) {
        var pin = makePin(item, index, now);
        pins[item.id] = pin;
        order.push(pin);
      });

      buildEdges();
    },

    setVisible: function (ids) {
      var set = {};
      ids.forEach(function (id) { set[id] = true; });
      order.forEach(function (p) { p.visible = !!set[p.id]; });

      if (selectedId && pins[selectedId] && !pins[selectedId].visible) {
        selectedId = null;
      }

      refreshSelection();
    },

    setImage: function (id, dataUrl) {
      var pin = pins[id];
      if (!pin) return;

      var img = pin.img;
      img.onload = function () { img.classList.add('ok'); };
      img.src = dataUrl;
    },

    select: function (id) {
      selectedId = (id && pins[id]) ? id : null;
      refreshSelection();
      if (selectedId) focusPin(selectedId);
    },

    reset: function () {
      selectedId = null;
      refreshSelection();
      var t = targetFor(INDONESIA.lat, INDONESIA.lon);
      flyTo(t.a, t.b, ZOOM.rest, 1100);
    },

    zoomBy: function (factor) {
      flyTo(view.a, view.b, clamp(view.zoom * factor, ZOOM.min, ZOOM.max), 380);
    },

    intro: function () {
      var t = targetFor(INDONESIA.lat, INDONESIA.lon);
      view.a = t.a + 1.9;
      view.b = 0.35;
      view.zoom = 2.6;
      flyTo(t.a, t.b, ZOOM.rest, 2800);
    },

    setActive: function (value) {
      active = !!value;
      if (active) start();
    },

    setAutoRotate: function (value) {
      autoRotate = !!value;
    },

    setLines: function (value) {
      linesOn = !!value;
    },

    setQuality: setQuality
  };

  var loader = new THREE.TextureLoader();

  loader.load(
    EARTH_URL,
    function (texture) {
      texture.anisotropy = Math.min(4, renderer.capabilities.getMaxAnisotropy());
      globeMat.uniforms.map.value = texture;

      setQuality(QUALITY);
      applyView();
      renderer.render(scene, camera);

      ready = true;
      send('ready');
      start();
    },
    undefined,
    function () {
      send('error', { message: 'The globe texture could not be loaded.' });
    }
  );

  window.addEventListener('resize', resize);
})();
''';

String buildGlobeHtml({
  required String threeJs,
  required String earthBase64,
  required String quality,
}) {
  final buffer = StringBuffer()
    ..write(_head)
    ..write('<script>')
    ..write(threeJs.replaceAll('</script', r'<\/script'))
    ..write('</script><script>')
    ..write("var EARTH_URL='data:image/jpeg;base64,$earthBase64';")
    ..write("var QUALITY='$quality';")
    ..write(_app)
    ..write('</script></body></html>');

  return buffer.toString();
}
