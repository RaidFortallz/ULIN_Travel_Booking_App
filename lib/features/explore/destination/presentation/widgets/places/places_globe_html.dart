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
  var R = 1;
  var INDONESIA = { lat: -2.5, lon: 118 };
  var ZOOM = { rest: 0.8, close: 0.6, min: 0.42, max: 1.5 };

  var ready = false;
  var active = true;
  var autoRotate = true;

  function send(type, payload) {
    try {
      var data = payload || {};
      data.type = type;
      UlinBridge.postMessage(JSON.stringify(data));
    } catch (e) {}
  }

  function clamp(v, lo, hi) { return Math.max(lo, Math.min(hi, v)); }

  function wrapPi(x) {
    var t = (x + Math.PI) % (2 * Math.PI);
    if (t < 0) t += 2 * Math.PI;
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
    new THREE.SphereGeometry(R * 1.12, 64, 48),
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
        '  gl_FragColor = vec4(0.0, 0.52, 0.6, clamp(i * 0.9, 0.0, 0.55));',
        '}'
      ].join('\n'),
      side: THREE.BackSide,
      transparent: true,
      depthWrite: false
    })
  );
  atmosphere.renderOrder = 1;
  scene.add(atmosphere);

  var home = targetFor(INDONESIA.lat, INDONESIA.lon);
  var view = { a: home.a + 1.9, b: 0.35, zoom: 2.4 };
  var anim = null;
  var fit = 6;
  var velA = 0;
  var velB = 0;
  var lastInteraction = performance.now();

  function resize() {
    var w = stage.clientWidth || window.innerWidth;
    var h = stage.clientHeight || window.innerHeight;
    if (!w || !h) return;
    renderer.setSize(w, h);
    camera.aspect = w / h;
    camera.updateProjectionMatrix();
    var half = Math.tan(camera.fov * DEG / 2);
    fit = (R * 1.08) / (half * Math.min(camera.aspect, 1));
  }

  function setQuality(level) {
    var dpr = window.devicePixelRatio || 1;
    var ratio = level === 'low' ? 1 : (level === 'high' ? Math.min(dpr, 2) : Math.min(dpr, 1.5));
    renderer.setPixelRatio(ratio);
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
      to: { a: view.a + wrapPi(a - view.a), b: clamp(b, -1.25, 1.25), zoom: zoom }
    };
    velA = 0;
    velB = 0;
  }

  var GEO_CORE = new THREE.CircleGeometry(0.021, 28);
  var GEO_HALO = new THREE.CircleGeometry(0.032, 28);
  var GEO_RING = new THREE.RingGeometry(0.036, 0.044, 40);
  var GEO_HIT = new THREE.SphereGeometry(0.075, 8, 6);
  var HIT_MAT = new THREE.MeshBasicMaterial({ visible: false });

  var pins = {};
  var order = [];
  var selectedId = null;

  function clearPins() {
    order.forEach(function (p) {
      spin.remove(p.group);
      p.haloMat.dispose();
      p.coreMat.dispose();
      p.ringMat.dispose();
    });
    pins = {};
    order = [];
  }

  function makePin(item, index) {
    var color = new THREE.Color(item.color);
    var group = new THREE.Group();
    var normal = ll(item.lat, item.lng, 1).normalize();

    group.position.copy(normal).multiplyScalar(R * 1.004);
    group.quaternion.setFromUnitVectors(new THREE.Vector3(0, 0, 1), normal);

    var haloMat = new THREE.MeshBasicMaterial({ color: 0xffffff, transparent: true, depthWrite: false });
    var coreMat = new THREE.MeshBasicMaterial({ color: color, transparent: true, depthWrite: false });
    var ringMat = new THREE.MeshBasicMaterial({
      color: color,
      transparent: true,
      opacity: 0,
      depthWrite: false,
      side: THREE.DoubleSide
    });

    var ring = new THREE.Mesh(GEO_RING, ringMat);
    ring.position.z = 0.0004;
    ring.renderOrder = 2;

    var halo = new THREE.Mesh(GEO_HALO, haloMat);
    halo.position.z = 0.0008;
    halo.renderOrder = 3;

    var core = new THREE.Mesh(GEO_CORE, coreMat);
    core.position.z = 0.0016;
    core.renderOrder = 4;

    var hit = new THREE.Mesh(GEO_HIT, HIT_MAT);
    hit.position.z = 0.01;

    group.add(ring);
    group.add(halo);
    group.add(core);
    group.add(hit);
    group.scale.setScalar(0.0001);

    var pin = {
      id: item.id,
      lat: item.lat,
      lng: item.lng,
      group: group,
      ring: ring,
      hit: hit,
      haloMat: haloMat,
      coreMat: coreMat,
      ringMat: ringMat,
      visible: true,
      scale: 0,
      opacity: 0,
      birth: performance.now() + 250 + index * 70,
      phase: Math.random()
    };

    hit.userData.pin = pin;
    spin.add(group);
    return pin;
  }

  function focusPin(id) {
    var p = pins[id];
    if (!p) return;
    var t = targetFor(p.lat, p.lng);
    flyTo(t.a, t.b - 0.14, ZOOM.close, 900);
  }

  var raycaster = new THREE.Raycaster();
  var mouse = new THREE.Vector2();

  function pick(clientX, clientY) {
    var rect = canvas.getBoundingClientRect();
    mouse.x = ((clientX - rect.left) / rect.width) * 2 - 1;
    mouse.y = -((clientY - rect.top) / rect.height) * 2 + 1;
    scene.updateMatrixWorld(true);
    raycaster.setFromCamera(mouse, camera);

    var targets = [];
    order.forEach(function (p) { if (p.visible) targets.push(p.hit); });
    targets.push(globe);

    var hits = raycaster.intersectObjects(targets, false);
    if (hits.length && hits[0].object.userData.pin) return hits[0].object.userData.pin.id;
    return null;
  }

  function handleTap(x, y) {
    var id = pick(x, y);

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

      var k = 0.0052 * clamp(view.zoom, 0.45, 1.2);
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
        view.a += 0.07 * dt;
      }
    }

    applyView();

    var follow = 1 - Math.pow(0.001, dt);

    for (var i = 0; i < order.length; i++) {
      var pin = order[i];

      if (now < pin.birth) {
        pin.group.scale.setScalar(0.0001);
        continue;
      }

      var sel = pin.id === selectedId;
      var targetScale = !pin.visible ? 0.5 : (sel ? 1.5 : 1.0);
      var targetOpacity = !pin.visible ? 0.14 : 1.0;

      pin.scale += (targetScale - pin.scale) * follow;
      pin.opacity += (targetOpacity - pin.opacity) * follow;
      pin.group.scale.setScalar(Math.max(0.0001, pin.scale));

      pin.haloMat.opacity = pin.opacity;
      pin.coreMat.opacity = pin.opacity;

      var ph = ((now / 1600) + pin.phase) % 1;
      pin.ring.scale.setScalar(1 + ph * 1.8);
      pin.ringMat.opacity = pin.visible ? (1 - ph) * (sel ? 0.8 : 0.5) * pin.opacity : 0;
    }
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
    setPins: function (list) {
      clearPins();
      list.forEach(function (item, index) {
        var pin = makePin(item, index);
        pins[item.id] = pin;
        order.push(pin);
      });
    },

    setVisible: function (ids) {
      var set = {};
      ids.forEach(function (id) { set[id] = true; });
      order.forEach(function (p) { p.visible = !!set[p.id]; });

      if (selectedId && pins[selectedId] && !pins[selectedId].visible) {
        selectedId = null;
      }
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

    intro: function () {
      var t = targetFor(INDONESIA.lat, INDONESIA.lon);
      view.a = t.a + 1.9;
      view.b = 0.35;
      view.zoom = 2.4;
      flyTo(t.a, t.b, ZOOM.rest, 2600);
    },

    setActive: function (value) {
      active = !!value;
      if (active) start();
    },

    setAutoRotate: function (value) {
      autoRotate = !!value;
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
