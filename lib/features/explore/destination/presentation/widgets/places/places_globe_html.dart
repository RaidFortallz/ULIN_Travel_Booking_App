const String _head = r'''<!DOCTYPE html>
<html>
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1,maximum-scale=1,user-scalable=no">
<style>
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
#stage { position: fixed; top: 0; left: 0; right: 0; bottom: 0; }
canvas { display: block; touch-action: none; }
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
  var ZOOM = { rest: 0.98, close: 0.55, min: 0.32, max: 1.7 };
  var ANCHOR = 1.075;
  var PHOTO_PX = 46;
  var SEL_PX = 68;
  var DOT_PX = 10;
  var GAP_PX = 8;
  var LAND_T = 38;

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
  stage.appendChild(canvas);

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

  var baseMat = new THREE.ShaderMaterial({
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
      '  vec3 n = normalize(vN);',
      '  float lit = clamp(dot(n, normalize(vec3(-0.4, 0.55, 1.0))), 0.0, 1.0);',
      '  vec3 col = mix(vec3(0.80, 0.91, 0.93), vec3(0.92, 0.97, 0.98), lit);',
      '  float rim = 1.0 - clamp(n.z, 0.0, 1.0);',
      '  col = mix(col, vec3(0.0, 0.478, 0.549), pow(rim, 2.2) * 0.5);',
      '  gl_FragColor = vec4(col, 1.0);',
      '}'
    ].join('\n')
  });
  var base = new THREE.Mesh(new THREE.SphereGeometry(R, 64, 48), baseMat);
  spin.add(base);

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
      '  float a = smoothstep(0.53, 0.78, c) * 0.62;',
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

  var dotsMat = new THREE.ShaderMaterial({
    uniforms: { uPx: { value: 600 } },
    vertexShader: [
      'attribute float aSize;',
      'attribute vec3 aColor;',
      'attribute float aAlpha;',
      'uniform float uPx;',
      'varying vec3 vColor;',
      'varying float vAlpha;',
      'void main() {',
      '  vec4 mv = modelViewMatrix * vec4(position, 1.0);',
      '  float facing = normalize(normalMatrix * position).z;',
      '  vColor = aColor;',
      '  vAlpha = aAlpha * smoothstep(0.0, 0.28, facing);',
      '  gl_PointSize = max(1.5, aSize * uPx / -mv.z);',
      '  gl_Position = projectionMatrix * mv;',
      '}'
    ].join('\n'),
    fragmentShader: [
      'varying vec3 vColor;',
      'varying float vAlpha;',
      'void main() {',
      '  float d = length(gl_PointCoord - vec2(0.5));',
      '  if (d > 0.5) discard;',
      '  float a = smoothstep(0.5, 0.32, d) * vAlpha;',
      '  gl_FragColor = vec4(vColor, a);',
      '}'
    ].join('\n'),
    transparent: true,
    depthWrite: false
  });
  var dots = null;

  function buildDots(img) {
    var w = 1024;
    var h = 512;
    var cv = document.createElement('canvas');
    cv.width = w;
    cv.height = h;
    var cx = cv.getContext('2d');
    cx.drawImage(img, 0, 0, w, h);
    var data = cx.getImageData(0, 0, w, h).data;

    function sample(lat, lon) {
      var u = (lon + 180) / 360;
      var v = (90 - lat) / 180;
      var x = Math.floor(((u % 1) + 1) % 1 * w) % w;
      var y = clamp(Math.floor(v * h), 0, h - 1);
      var i = (y * w + x) * 4;
      return [data[i], data[i + 1], data[i + 2]];
    }

    function dist(a, b) {
      var dr = a[0] - b[0], dg = a[1] - b[1], db = a[2] - b[2];
      return Math.sqrt(dr * dr + dg * dg + db * db);
    }

    var oceanSpots = [[0, -140], [-15, -120], [10, -150], [-5, -25], [20, -45], [-30, -15], [-30, 80], [-10, 75], [-20, -100], [25, -170]];
    var landSpots = [[25, 15], [-5, -60], [60, 100], [-25, 134], [45, -100]];
    var ref = [0, 0, 0];

    oceanSpots.forEach(function (s) {
      var c = sample(s[0], s[1]);
      ref[0] += c[0]; ref[1] += c[1]; ref[2] += c[2];
    });
    ref = [ref[0] / oceanSpots.length, ref[1] / oceanSpots.length, ref[2] / oceanSpots.length];

    function landness(c) { return smooth(LAND_T * 0.6, LAND_T * 1.4, dist(c, ref)); }

    var oceanScore = 0;
    oceanSpots.forEach(function (s) { oceanScore += landness(sample(s[0], s[1])); });
    oceanScore /= oceanSpots.length;

    var landScore = 0;
    landSpots.forEach(function (s) { landScore += landness(sample(s[0], s[1])); });
    landScore /= landSpots.length;

    var textureMode = !(oceanScore < 0.25 && landScore > 0.5);

    var n = QUALITY === 'low' ? 5200 : (QUALITY === 'high' ? 12000 : 8200);
    var spacing = Math.sqrt(4 * Math.PI / n);
    var ga = Math.PI * (3 - Math.sqrt(5));

    var pos = new Float32Array(n * 3);
    var size = new Float32Array(n);
    var col = new Float32Array(n * 3);
    var alpha = new Float32Array(n);

    for (var i = 0; i < n; i++) {
      var y = 1 - (i + 0.5) * 2 / n;
      var rr = Math.sqrt(1 - y * y);
      var th = ga * i;
      var px = Math.cos(th) * rr;
      var pz = Math.sin(th) * rr;

      var lat = Math.asin(y) / DEG;
      var theta = Math.atan2(pz, -px);
      if (theta < 0) theta += TAU;
      var lon = theta / DEG - 180;

      var c = sample(lat, lon);
      var land = textureMode ? 1 : landness(c);
      var lum = (0.3 * c[0] + 0.59 * c[1] + 0.11 * c[2]) / 255;

      pos[i * 3] = px * 1.002;
      pos[i * 3 + 1] = y * 1.002;
      pos[i * 3 + 2] = pz * 1.002;

      if (textureMode) {
        size[i] = spacing * 0.55;
        col[i * 3] = lerp(c[0] / 255, 0.0, 0.35);
        col[i * 3 + 1] = lerp(c[1] / 255, 0.478, 0.35);
        col[i * 3 + 2] = lerp(c[2] / 255, 0.549, 0.35);
        alpha[i] = 0.95;
      } else if (land > 0.5) {
        var t = clamp((lum - 0.2) / 0.6, 0, 1);
        size[i] = spacing * 0.68;
        col[i * 3] = lerp(0.0, 0.10, t);
        col[i * 3 + 1] = lerp(0.40, 0.60, t);
        col[i * 3 + 2] = lerp(0.47, 0.66, t);
        alpha[i] = 0.95;
      } else {
        size[i] = spacing * 0.34;
        col[i * 3] = 0.45;
        col[i * 3 + 1] = 0.74;
        col[i * 3 + 2] = 0.80;
        alpha[i] = 0.30;
      }
    }

    var geo = new THREE.BufferGeometry();
    geo.setAttribute('position', new THREE.BufferAttribute(pos, 3));
    geo.setAttribute('aSize', new THREE.BufferAttribute(size, 1));
    geo.setAttribute('aColor', new THREE.BufferAttribute(col, 3));
    geo.setAttribute('aAlpha', new THREE.BufferAttribute(alpha, 1));

    dots = new THREE.Points(geo, dotsMat);
    dots.renderOrder = 2;
    dots.frustumCulled = false;
    spin.add(dots);

    send('log', { textureMode: textureMode, oceanScore: oceanScore, landScore: landScore });
  }

  var home = targetFor(INDONESIA.lat, INDONESIA.lon);
  var view = { a: home.a + 1.9, b: 0.35, zoom: 2.6 };
  var anim = null;
  var fit = 6;
  var velA = 0;
  var velB = 0;
  var lastInteraction = performance.now();

  function updatePx() {
    dotsMat.uniforms.uPx.value = canvas.height / (2 * Math.tan(camera.fov * DEG / 2));
  }

  function resize() {
    var w = stage.clientWidth || window.innerWidth;
    var h = stage.clientHeight || window.innerHeight;
    if (!w || !h) return;
    renderer.setSize(w, h);
    camera.aspect = w / h;
    camera.updateProjectionMatrix();
    var half = Math.tan(camera.fov * DEG / 2);
    fit = (R * 1.08) / (half * Math.min(camera.aspect, 1));
    updatePx();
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

  function drawMarker(cv, img, color) {
    var s = cv.width;
    var c = s / 2;
    var g = cv.getContext('2d');
    g.clearRect(0, 0, s, s);

    g.save();
    g.shadowColor = 'rgba(0,0,0,0.38)';
    g.shadowBlur = s * 0.06;
    g.shadowOffsetY = s * 0.02;
    g.beginPath();
    g.arc(c, c, s * 0.40, 0, TAU);
    g.fillStyle = '#ffffff';
    g.fill();
    g.restore();

    g.beginPath();
    g.arc(c, c, s * 0.40, 0, TAU);
    g.fillStyle = color;
    g.fill();

    g.beginPath();
    g.arc(c, c, s * 0.34, 0, TAU);
    g.fillStyle = '#ffffff';
    g.fill();

    g.save();
    g.beginPath();
    g.arc(c, c, s * 0.305, 0, TAU);
    g.clip();

    if (img && img.width) {
      var sc = Math.max((s * 0.61) / img.width, (s * 0.61) / img.height);
      var dw = img.width * sc;
      var dh = img.height * sc;
      g.drawImage(img, c - dw / 2, c - dh / 2, dw, dh);
    } else {
      var grad = g.createLinearGradient(0, 0, s, s);
      grad.addColorStop(0, color);
      grad.addColorStop(1, '#ffffff');
      g.fillStyle = grad;
      g.fillRect(0, 0, s, s);
    }

    g.restore();
  }

  var dotTextures = {};

  function dotTexture(color) {
    if (dotTextures[color]) return dotTextures[color];

    var cv = document.createElement('canvas');
    cv.width = 64;
    cv.height = 64;
    var g = cv.getContext('2d');

    g.shadowColor = 'rgba(0,0,0,0.3)';
    g.shadowBlur = 4;
    g.beginPath();
    g.arc(32, 32, 24, 0, TAU);
    g.fillStyle = '#ffffff';
    g.fill();
    g.shadowBlur = 0;
    g.beginPath();
    g.arc(32, 32, 18, 0, TAU);
    g.fillStyle = color;
    g.fill();

    var tex = new THREE.CanvasTexture(cv);
    dotTextures[color] = tex;
    return tex;
  }

  var ringCanvas = document.createElement('canvas');
  ringCanvas.width = 128;
  ringCanvas.height = 128;
  (function () {
    var g = ringCanvas.getContext('2d');
    g.beginPath();
    g.arc(64, 64, 56, 0, TAU);
    g.lineWidth = 6;
    g.strokeStyle = '#ffffff';
    g.stroke();
  })();
  var ringMat = new THREE.SpriteMaterial({
    map: new THREE.CanvasTexture(ringCanvas),
    color: 0x007a8c,
    transparent: true,
    depthWrite: false
  });
  var ringSprite = new THREE.Sprite(ringMat);
  ringSprite.renderOrder = 11;
  ringSprite.visible = false;
  spin.add(ringSprite);

  var pins = {};
  var order = [];
  var byPriority = [];
  var edges = [];
  var selectedId = null;

  function disposePin(p) {
    spin.remove(p.photo);
    spin.remove(p.dot);
    spin.remove(p.stem);
    p.photoMat.map.dispose();
    p.photoMat.dispose();
    p.dotMat.dispose();
    p.stemMat.dispose();
    p.stemGeo.dispose();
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
    byPriority = [];
    ringSprite.visible = false;
  }

  function makePin(item, index, now) {
    var normal = ll(item.lat, item.lng, 1).normalize();
    var anchor = normal.clone().multiplyScalar(ANCHOR);

    var cv = document.createElement('canvas');
    cv.width = 256;
    cv.height = 256;
    drawMarker(cv, null, item.color);

    var photoTex = new THREE.CanvasTexture(cv);
    var photoMat = new THREE.SpriteMaterial({ map: photoTex, transparent: true, depthWrite: false });
    var photo = new THREE.Sprite(photoMat);
    photo.position.copy(anchor);
    photo.renderOrder = 10;
    photo.scale.set(0.0001, 0.0001, 1);

    var dotMat = new THREE.SpriteMaterial({ map: dotTexture(item.color), transparent: true, depthWrite: false });
    var dot = new THREE.Sprite(dotMat);
    dot.position.copy(normal.clone().multiplyScalar(1.012));
    dot.renderOrder = 9;
    dot.scale.set(0.0001, 0.0001, 1);

    var stemGeo = new THREE.BufferGeometry().setFromPoints([
      normal.clone().multiplyScalar(1.008),
      anchor
    ]);
    var stemMat = new THREE.LineBasicMaterial({ color: 0xffffff, transparent: true, opacity: 0, depthWrite: false });
    var stem = new THREE.Line(stemGeo, stemMat);
    stem.renderOrder = 7;
    stem.frustumCulled = false;

    spin.add(stem);
    spin.add(dot);
    spin.add(photo);

    return {
      id: item.id,
      lat: item.lat,
      lng: item.lng,
      color: item.color,
      rating: item.rating || 0,
      normal: normal,
      anchor: anchor,
      photo: photo,
      photoMat: photoMat,
      photoTex: photoTex,
      canvas: cv,
      dot: dot,
      dotMat: dotMat,
      stem: stem,
      stemMat: stemMat,
      stemGeo: stemGeo,
      visible: true,
      want: false,
      photoK: 0,
      birthK: 0,
      vis: 0.16,
      selK: 0,
      sx: 0,
      sy: 0,
      facing: 0,
      hitR: 0,
      dist: 5,
      wpp: 0.001,
      birth: now + 700 + index * 90
    };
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
    flyTo(t.a, t.b - 0.12, Math.min(view.zoom, ZOOM.close + 0.2), 900);
  }

  function pickPin(x, y) {
    var best = null;
    var bestD = 1e9;

    for (var i = 0; i < order.length; i++) {
      var p = order[i];
      if (!p.visible || p.facing < 0.15 || p.birthK < 0.5) continue;

      var r = Math.max(p.hitR, 14 * uiScale) + 6;
      var dx = x - p.sx;
      var dy = y - p.sy;
      var d = Math.sqrt(dx * dx + dy * dy);

      if (d < r && d < bestD) {
        best = p;
        bestD = d;
      }
    }

    return best ? best.id : null;
  }

  function handleTap(x, y) {
    var rect = canvas.getBoundingClientRect();
    var id = pickPin(x - rect.left, y - rect.top);

    if (id) {
      selectedId = id;
      focusPin(id);
      send('pin', { id: id });
    } else if (selectedId) {
      selectedId = null;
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

  function layoutMarkers(now, dt) {
    var W = stage.clientWidth || 1;
    var H = stage.clientHeight || 1;
    var wppBase = 2 * Math.tan(camera.fov * DEG / 2) / H;

    scene.updateMatrixWorld(true);

    var i;
    var p;

    for (i = 0; i < order.length; i++) {
      p = order[i];
      tmpV.copy(p.anchor).applyMatrix4(spin.matrixWorld);
      tmpN.copy(p.normal).transformDirection(spin.matrixWorld);
      tmpC.copy(camera.position).sub(tmpV);
      p.dist = tmpC.length();
      tmpC.normalize();
      p.facing = tmpN.dot(tmpC);
      tmpP.copy(tmpV).project(camera);
      p.sx = (tmpP.x * 0.5 + 0.5) * W;
      p.sy = (-tmpP.y * 0.5 + 0.5) * H;
      p.wpp = wppBase * p.dist;
    }

    var placed = [];

    function place(q) {
      q.want = false;
      if (!q.visible || q.facing < 0.18) return;

      var isSel = q.id === selectedId;
      var rad = ((isSel ? SEL_PX : PHOTO_PX) * uiScale) / 2;
      var ok = true;

      if (!isSel) {
        for (var k = 0; k < placed.length; k++) {
          var o = placed[k];
          var dx = q.sx - o.x;
          var dy = q.sy - o.y;
          if (Math.sqrt(dx * dx + dy * dy) < rad + o.r + GAP_PX * uiScale) {
            ok = false;
            break;
          }
        }
      }

      if (ok) {
        q.want = true;
        placed.push({ x: q.sx, y: q.sy, r: rad });
      }
    }

    var sel = selectedId ? pins[selectedId] : null;
    if (sel) place(sel);

    for (i = 0; i < byPriority.length; i++) {
      if (byPriority[i] !== sel) place(byPriority[i]);
    }

    var follow = 1 - Math.pow(0.0008, dt);

    for (i = 0; i < order.length; i++) {
      p = order[i];

      p.birthK += ((now >= p.birth ? 1 : 0) - p.birthK) * follow;
      p.photoK += ((p.want ? 1 : 0) - p.photoK) * follow;
      p.vis += ((p.visible ? 1 : 0.16) - p.vis) * follow;
      p.selK += ((p.id === selectedId ? 1 : 0) - p.selK) * follow;

      var face = smooth(0.08, 0.3, p.facing);
      var photoPx = lerp(PHOTO_PX, SEL_PX, p.selK) * uiScale * p.photoK * p.birthK;
      var dotPx = DOT_PX * uiScale * p.birthK * (1 - 0.35 * p.photoK) * (p.visible ? 1 : 0.7);

      p.photo.scale.set(photoPx * p.wpp + 0.00001, photoPx * p.wpp + 0.00001, 1);
      p.photoMat.opacity = face * p.vis * clamp(p.photoK * 1.4, 0, 1);

      p.dot.scale.set(dotPx * p.wpp + 0.00001, dotPx * p.wpp + 0.00001, 1);
      p.dotMat.opacity = face * (p.visible ? 1 : 0.35);

      p.stemMat.opacity = face * p.vis * p.photoK * 0.7;
      p.hitR = Math.max(photoPx, dotPx) / 2;
    }

    if (sel && sel.photoK > 0.05) {
      var ph = (now / 1700) % 1;
      var rs = SEL_PX * uiScale * (1.12 + 0.5 * ph) * sel.wpp;
      ringSprite.visible = true;
      ringSprite.position.copy(sel.anchor);
      ringSprite.scale.set(rs, rs, 1);
      ringMat.color.set(sel.color);
      ringMat.opacity = (1 - ph) * 0.7 * smooth(0.08, 0.3, sel.facing);
    } else {
      ringSprite.visible = false;
    }

    var selColor = sel ? sel.color : null;

    for (i = 0; i < edges.length; i++) {
      var e = edges[i];
      var both = e.a.visible && e.b.visible && linesOn;
      var hot = !!sel && (e.a === sel || e.b === sel);
      var target = both ? (hot ? 0.9 : 0.3) : 0;

      e.alpha += (target - e.alpha) * follow;
      e.mat.uniforms.uAlpha.value = e.alpha;
      e.mat.uniforms.uTime.value = now / 1000;
      e.mat.uniforms.uFlow.value = hot ? 1 : 0.35;

      if (hot) e.mat.uniforms.uColor.value.set(selColor);
      else e.mat.uniforms.uColor.value.set(0x007a8c);
    }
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
        view.a += 0.06 * dt;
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
    },

    setPins: function (list) {
      clearPins();
      var now = performance.now();

      list.forEach(function (item, index) {
        var pin = makePin(item, index, now);
        pins[item.id] = pin;
        order.push(pin);
      });

      byPriority = order.slice().sort(function (x, y) { return y.rating - x.rating; });
      buildEdges();
    },

    setVisible: function (ids) {
      var set = {};
      ids.forEach(function (id) { set[id] = true; });
      order.forEach(function (p) { p.visible = !!set[p.id]; });

      if (selectedId && pins[selectedId] && !pins[selectedId].visible) {
        selectedId = null;
      }
    },

    setImage: function (id, dataUrl) {
      var pin = pins[id];
      if (!pin) return;

      var im = new Image();
      im.onload = function () {
        if (pins[id] !== pin) return;
        drawMarker(pin.canvas, im, pin.color);
        pin.photoTex.needsUpdate = true;
      };
      im.src = dataUrl;
    },

    select: function (id) {
      selectedId = (id && pins[id]) ? id : null;
      if (selectedId) focusPin(selectedId);
    },

    reset: function () {
      selectedId = null;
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

  var earth = new Image();

  earth.onload = function () {
    try {
      buildDots(earth);
    } catch (err) {
      send('error', { message: 'The globe texture could not be processed.' });
      return;
    }

    setQuality(QUALITY);
    applyView();
    renderer.render(scene, camera);

    ready = true;
    send('ready');
    start();
  };

  earth.onerror = function () {
    send('error', { message: 'The globe texture could not be loaded.' });
  };

  earth.src = EARTH_URL;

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
