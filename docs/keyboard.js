// The 3D keyboard behind the page. Every part is drawn here; no model or texture file is loaded.
import {
  WebGLRenderer, Scene, PerspectiveCamera, Mesh, Group, BufferGeometry, BufferAttribute, PlaneGeometry, ExtrudeGeometry, Shape,
  MeshPhysicalMaterial, MeshBasicMaterial, ShadowMaterial, DirectionalLight, HemisphereLight, CanvasTexture, Vector2, Vector3,
  Raycaster, Color, PCFShadowMap, SRGBColorSpace, NeutralToneMapping, PMREMGenerator, BoxGeometry, BackSide, MathUtils,
} from "./vendor/three.js";

const cream = "#fff1dc", ink = "#1d0f0a";

/** Accent marks as strokes in a 24 × 24 box, for the keycaps and for the marks that fly to the text. */
export const marks = {
  sắc: "M8 17 16 7", huyền: "M8 7 16 17", hỏi: "M8.5 7.5C9 4 16 4 16 8.5c0 3.5-4 3-4 7.5", ngã: "M4.5 14C7 7.5 10 8.5 12 11s5.5 3 7.5-3",
  nặng: "M12 12v.01", mũ: "M5 16l7-8 7 8", trăng: "M5 8c2 8.5 12 8.5 14 0", móc: "M9 16c6 0 7-4 6-9", ngang: "M5 12h14",
};
const markWidth = name => name === "nặng" ? 6.5 : 3.4;
const toneKeys = { s: "sắc", f: "huyền", r: "hỏi", x: "ngã", j: "nặng" };

// Rows of [key, width]. The board is 10 keys wide.
const rows = [
  { at: 0, keys: [..."qwertyuiop"].map(k => [k, 1]) },
  { at: 0.5, keys: [..."asdfghjkl"].map(k => [k, 1]) },
  { at: 0, keys: [["play", 1.5], ...[..."zxcvbnm"].map(k => [k, 1]), ["back", 1.5]] },
  { at: 0, keys: [["globe", 1.5], [" ", 7], ["enter", 1.5]] },
];

// A sculpted keycap: rounded rings stacked from the base up over a soft edge, then a shallow dish.
function capGeometry(width) {
  const corner = 7, ring = [], position = [], uv = [], index = [];
  const add = (inset, y, radius) => ring.push([inset, y, radius]);
  add(0.03, 0, 0.1); add(0.045, 0.1, 0.11); add(0.105, 0.36, 0.15);
  for (let k = 1; k <= 6; k++) { const a = k / 6 * Math.PI / 2; add(0.105 + 0.075 * (1 - Math.cos(a)), 0.36 + 0.075 * Math.sin(a), 0.15); }
  for (let k = 1; k <= 7; k++) { const t = k / 8; add(0.18 + t * 0.3, 0.435 - 0.04 * Math.sin(t * Math.PI / 2), Math.max(0.15 - t * 0.13, 0.015)); }
  const count = 4 * (corner + 1);
  for (const [inset, y, radius] of ring) {
    const hx = width / 2 - inset, hz = 0.5 - inset, r = Math.min(radius, hz);
    for (let q = 0; q < 4; q++) for (let s = 0; s <= corner; s++) {
      const a = (q + s / corner) * Math.PI / 2, sx = q === 0 || q === 3 ? 1 : -1, sz = q < 2 ? 1 : -1;
      const x = sx * (hx - r) + Math.cos(a) * r, z = sz * (hz - r) + Math.sin(a) * r;
      position.push(x, y, z); uv.push(x / width + 0.5, 0.5 - z);
    }
  }
  for (let k = 0; k < ring.length - 1; k++) for (let s = 0; s < count; s++) {
    const a = k * count + s, b = k * count + (s + 1) % count;
    index.push(a, a + count, b, b, a + count, b + count);
  }
  const last = (ring.length - 1) * count, middle = position.length / 3;
  position.push(0, 0.394, 0); uv.push(0.5, 0.5);
  for (let s = 0; s < count; s++) index.push(last + s, middle, last + (s + 1) % count);
  const g = new BufferGeometry();
  g.setAttribute("position", new BufferAttribute(new Float32Array(position), 3));
  g.setAttribute("uv", new BufferAttribute(new Float32Array(uv), 2));
  g.setIndex(index); g.computeVertexNormals();
  return g;
}

function capTexture([key, width], dark) {
  const px = 256, canvas = document.createElement("canvas"), c = canvas.getContext("2d");
  canvas.width = px * width; canvas.height = px;
  c.fillStyle = dark ? ink : cream; c.fillRect(0, 0, canvas.width, px);
  c.fillStyle = c.strokeStyle = dark ? cream : ink; c.lineCap = c.lineJoin = "round"; c.textBaseline = "middle"; c.textAlign = "center";
  const font = size => c.font = `800 ${size}px Bricolage, system-ui, sans-serif`;
  const stroke = (path, x, y, size, line) => { c.save(); c.translate(x, y); c.scale(size / 24, size / 24); c.lineWidth = line; c.stroke(new Path2D(path)); c.restore(); };
  if (key in toneKeys) {
    font(96); c.fillText(key.toUpperCase(), 98, 134);
    stroke(marks[toneKeys[key]], 134, 84, 74, markWidth(toneKeys[key]));
  } else if (key === "play") { font(84); c.fillText("VI", canvas.width / 2, 134); }
  else if (key === "back") stroke("M9 6h11v12H9l-5-6zM12 10l4 4M16 10l-4 4", canvas.width / 2 - 52, 78, 104, 1.9);
  else if (key === "enter") stroke("M19 6v5a2 2 0 0 1-2 2H5M9 9l-4 4 4 4", canvas.width / 2 - 52, 78, 104, 1.9);
  else if (key === "globe") stroke("M12 3a9 9 0 1 0 0 18 9 9 0 0 0 0-18M3 12h18M12 3c-5 5-5 13 0 18M12 3c5 5 5 13 0 18", canvas.width / 2 - 52, 78, 104, 1.7);
  else if (key === "q") { font(104); c.fillText("O", px / 2, 134); stroke("M13 13l7 7", px / 2 - 28, 112, 74, 5); }
  else if (key !== " ") { font(104); c.fillText(key.toUpperCase(), px / 2, 134); }
  const t = new CanvasTexture(canvas); t.colorSpace = SRGBColorSpace; t.anisotropy = 8;
  return t;
}

// A small studio for reflections: a warm room with two soft lamps.
function studio(renderer) {
  const room = new Scene(), box = new Mesh(new BoxGeometry(20, 12, 20), new MeshBasicMaterial({ color: new Color("#c9a493").multiplyScalar(0.55), side: BackSide }));
  const lamp = (x, y, z, w, h, power) => { const m = new Mesh(new PlaneGeometry(w, h), new MeshBasicMaterial({ color: new Color(cream).multiplyScalar(power), side: 2 })); m.position.set(x, y, z); m.lookAt(0, 0, 0); room.add(m); };
  room.add(box); lamp(-6, 5, -4, 7, 4, 7); lamp(7, 4, 2, 3, 6, 3); lamp(0, 5.5, 5, 9, 2, 2.4);
  const pm = new PMREMGenerator(renderer), map = pm.fromScene(room, 0.03).texture;
  pm.dispose();
  return map;
}

// Where the camera stands for each section: turn and tilt in degrees, how much of the width (and of the height) the board
// fills, where its middle sits on the screen, and which keys stand up.
const poses = {
  wide: [
    { turn: -11, tilt: 46, fill: 0.72, tall: 0.6, x: 0.655, y: 0.735, look: [5, 2], up: "" },
    { turn: 17, tilt: 38, fill: 0.84, tall: 0.72, x: 0.655, y: 0.81, look: [5, 2], up: "sfrxj" },
    { turn: -26, tilt: 38, fill: 1, tall: 0.86, x: 0.62, y: 0.73, look: [5, 1.2], up: "this" },
    { turn: 15, tilt: 52, fill: 0.62, tall: 0.62, x: 0.755, y: 0.5, look: [5, 2], up: "\u0001globe" },
  ],
  narrow: [
    { turn: 0, tilt: 68, fill: 0.96, tall: 0.42, x: 0.5, y: 0.615, look: [5, 2], up: "" },
    { turn: 16, tilt: 46, fill: 1.3, tall: 0.6, x: 0.5, y: 0.76, look: [4.2, 1.4], up: "sfrxj" },
    { turn: -14, tilt: 50, fill: 1.1, tall: 0.5, x: 0.5, y: 0.72, look: [5, 1.2], up: "this" },
    { turn: 8, tilt: 60, fill: 0.86, tall: 0.28, x: 0.5, y: 0.86, look: [5, 2], up: "\u0001globe" },
  ],
};
const isUp = (pose, id) => pose.up.startsWith("\u0001") ? pose.up.slice(1) === id : id.length === 1 && pose.up.includes(id);

export async function createKeyboard(canvas, { onKey, still }) {
  await document.fonts.load("800 96px Bricolage");
  const renderer = new WebGLRenderer({ canvas, alpha: true, antialias: true, powerPreference: "high-performance" });
  renderer.shadowMap.enabled = true; renderer.shadowMap.type = PCFShadowMap;
  renderer.toneMapping = NeutralToneMapping; renderer.toneMappingExposure = 1.02;
  const scene = new Scene(), camera = new PerspectiveCamera(26, 1, 0.1, 120), board = new Group(), keys = new Map();
  scene.environment = studio(renderer); scene.environmentIntensity = 0.55; scene.add(board);

  const sun = new DirectionalLight("#fff4e6", 2.7);
  sun.position.set(-5, 12, 0.5); sun.target.position.set(5, 0, 2); sun.castShadow = true;
  Object.assign(sun.shadow.camera, { left: -11, right: 11, top: 9, bottom: -9, near: 1, far: 32 });
  sun.shadow.mapSize.set(2048, 2048); sun.shadow.radius = 5; sun.shadow.bias = -0.0004; sun.shadow.normalBias = 0.02;
  board.add(sun, sun.target); scene.add(new HemisphereLight("#fff1dc", "#e0634a", 1.25));

  // The tray, in the page's own red so that the keys seem to grow out of the page.
  const w = 10.7, d = 4.7, r = 0.42, s = new Shape();
  s.moveTo(r, 0).lineTo(w - r, 0).quadraticCurveTo(w, 0, w, r).lineTo(w, d - r).quadraticCurveTo(w, d, w - r, d).lineTo(r, d).quadraticCurveTo(0, d, 0, d - r).lineTo(0, r).quadraticCurveTo(0, 0, r, 0);
  const tray = new Mesh(new ExtrudeGeometry(s, { depth: 0.34, bevelSize: 0.07, bevelThickness: 0.07, bevelSegments: 5, curveSegments: 14 }), new MeshPhysicalMaterial({ color: "#b3200d", roughness: 0.7, clearcoat: 0.12, clearcoatRoughness: 0.6, envMapIntensity: 0.4 }));
  tray.rotation.x = Math.PI / 2; tray.position.set(-0.35, 0.02, -0.35); tray.castShadow = tray.receiveShadow = true;
  const floor = new Mesh(new PlaneGeometry(80, 80), new ShadowMaterial({ color: "#3d0a03", opacity: 0.5 }));
  floor.rotation.x = -Math.PI / 2; floor.position.y = -0.4; floor.receiveShadow = true;
  board.add(tray, floor);

  const shapes = new Map();
  rows.forEach((row, z) => {
    let x = row.at;
    for (const key of row.keys) {
      const [id, width] = key, dark = id in toneKeys || id.length > 1;
      if (!shapes.has(width)) shapes.set(width, capGeometry(width));
      const mesh = new Mesh(shapes.get(width), new MeshPhysicalMaterial({ map: capTexture(key, dark), roughness: dark ? 0.46 : 0.58, clearcoat: dark ? 0.25 : 0.08, clearcoatRoughness: 0.5 }));
      mesh.position.set(x + width / 2, 0.12, z + 0.5); mesh.castShadow = mesh.receiveShadow = true; mesh.userData.id = id;
      board.add(mesh); keys.set(id, { mesh, down: 0, held: 0, lift: 0 });
      x += width;
    }
  });

  let width = 0, height = 0, set = poses.wide, at = 0, goal = 0, running = false, last = 0;
  const pointer = new Vector2(), lean = new Vector2(), ray = new Raycaster(), v = new Vector3();

  function resize() {
    width = canvas.clientWidth; height = canvas.clientHeight; set = width / height < 0.85 ? poses.narrow : poses.wide;
    renderer.setPixelRatio(Math.min(devicePixelRatio, width < 700 ? 2 : 1.75)); renderer.setSize(width, height, false);
    wake();
  }
  // Blend the two poses around the scroll position; each pose holds for a while in the middle of its section.
  function pose() {
    const i = Math.min(Math.floor(at), set.length - 2), t = MathUtils.smoothstep(at - i, 0.18, 0.82), a = set[i], b = set[i + 1], mix = k => MathUtils.lerp(a[k], b[k], t);
    return { turn: mix("turn"), tilt: mix("tilt"), fill: mix("fill"), tall: mix("tall"), x: mix("x"), y: mix("y"), look: [0, 1].map(k => MathUtils.lerp(a.look[k], b.look[k], t)), near: t < 0.5 ? a : b };
  }
  function place() {
    const p = pose(), aspect = width / height, half = Math.tan(MathUtils.degToRad(camera.fov / 2));
    const tilt = MathUtils.degToRad(p.tilt - lean.y * 3), turn = MathUtils.degToRad(p.turn + lean.x * 5);
    const far = Math.max(5.4 / (half * aspect * p.fill), 3.3 / (half * p.tall));
    const [x, z] = p.look;
    camera.position.set(x + Math.sin(turn) * Math.cos(tilt) * far, Math.sin(tilt) * far, z + Math.cos(turn) * Math.cos(tilt) * far);
    camera.lookAt(x, 0, z); camera.aspect = aspect;
    camera.setViewOffset(width, height, (0.5 - p.x) * width, (0.5 - p.y) * height, width, height);
    camera.updateMatrixWorld();
    return p;
  }
  function frame(now) {
    const dt = MathUtils.clamp((now - last) / 1000, 0, 0.05), ease = rate => still.matches ? 1 : 1 - Math.exp(-rate * dt);
    last = now;
    let moving = 0;
    const go = (from, to, rate) => { const next = from + (to - from) * ease(rate); moving = Math.max(moving, Math.abs(to - next)); return Math.abs(to - next) < 0.0004 ? to : next; };
    at = go(at, goal, 7); lean.x = go(lean.x, pointer.x, 4); lean.y = go(lean.y, pointer.y, 4);
    const p = place();
    for (const [id, k] of keys) {
      const held = k.held > now;
      if (held) moving = 1;
      k.down = go(k.down, held ? 1 : 0, held ? 48 : 16); k.lift = go(k.lift, isUp(p.near, id) ? 0.55 : 0, 7);
      k.mesh.position.y = 0.12 + k.lift - k.down * (0.19 + k.lift * 0.45);
    }
    renderer.render(scene, camera);
    if (moving > 0.0004) requestAnimationFrame(frame); else running = false;
  }
  function wake() { if (!running && !document.hidden) { running = true; last = performance.now(); requestAnimationFrame(frame); } }
  const hit = e => {
    const b = canvas.getBoundingClientRect();
    ray.setFromCamera(new Vector2((e.clientX - b.left) / b.width * 2 - 1, 1 - (e.clientY - b.top) / b.height * 2), camera);
    return ray.intersectObjects([...keys.values()].map(k => k.mesh), false)[0]?.object.userData.id;
  };
  canvas.addEventListener("click", e => { const id = hit(e); if (id) onKey(id); });
  addEventListener("pointermove", e => {
    if (e.pointerType !== "mouse") return;
    pointer.set(e.clientX / innerWidth * 2 - 1, e.clientY / innerHeight * 2 - 1);
    if (e.target === canvas) canvas.style.cursor = hit(e) ? "pointer" : "";
    if (!still.matches) wake();
  }, { passive: true });
  document.addEventListener("visibilitychange", wake);
  new ResizeObserver(resize).observe(canvas);
  resize(); place(); renderer.render(scene, camera);

  return {
    press(id) { const k = keys.get(id); if (k) { k.held = performance.now() + 95; wake(); } },
    /** Follow the page: which section is on screen, and how far to move the keyboard up with the text. */
    scrollTo(section, up) {
      canvas.style.transform = up ? `translateY(${-up}px)` : "";
      goal = Math.min(Math.max(section, 0), set.length - 1); wake(); },
    /** Where the top of a key is on the screen, in pixels. */
    spot(id) {
      const k = keys.get(id);
      if (!k) return null;
      v.set(0, 0.42, 0).applyMatrix4(k.mesh.matrixWorld).project(camera);
      return { x: (v.x + 1) / 2 * width, y: (1 - v.y) / 2 * height };
    },
  };
}
