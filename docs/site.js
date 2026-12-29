import { telex, finish } from "./telex.js";

const $ = (q, from = document) => from.querySelector(q), $$ = (q, from = document) => [...from.querySelectorAll(q)];
const still = matchMedia("(prefers-reduced-motion: reduce)");
const wait = ms => new Promise(done => setTimeout(done, ms));
let board = null, marks = {};

// Which accent a key added, by comparing the letter before and after.
const accent = { "\u0301": "sắc", "\u0300": "huyền", "\u0309": "hỏi", "\u0303": "ngã", "\u0323": "nặng", "\u0302": "mũ", "\u0306": "trăng", "\u031b": "móc" };
function added(before, after) {
  const a = [...before], b = [...after], at = b.findIndex((c, i) => c !== a[i]);
  if (at < 0 || b.length !== a.length) return null;
  const old = [...(a[at] ?? "").normalize("NFD")], mark = [...b[at].normalize("NFD")].find(c => accent[c] && !old.includes(c));
  return mark ? { at, name: accent[mark] } : b[at] === "đ" ? { at, name: "ngang" } : null;
}

// A mark leaves its key and lands on the letter.
function fly(name, key, target, colour) {
  const from = board?.spot(key);
  if (!from || !target || still.matches) return Promise.resolve();
  const size = Math.max(target.width, target.height * 0.36), svg = document.createElementNS("http://www.w3.org/2000/svg", "svg");
  svg.setAttribute("viewBox", "0 0 24 24"); svg.setAttribute("class", "mark"); svg.style.cssText = `width:${size}px;height:${size}px;color:${colour}`;
  svg.innerHTML = `<path d="${marks[name]}" stroke-width="${name === "nặng" ? 6.5 : 4.2}"/>`;
  document.body.append(svg);
  const low = name === "nặng", to = { x: target.left + target.width / 2, y: low ? target.bottom - target.height * 0.08 : target.top + target.height * 0.26 };
  const spot = (x, y, s, r) => `translate(${x - size / 2}px,${y - size / 2}px) rotate(${r}deg) scale(${s})`;
  return svg.animate([
    { transform: spot(from.x, from.y, 0.45, 0), easing: "cubic-bezier(.2,.7,.4,1)" },
    { transform: spot((from.x * 2 + to.x) / 3, Math.min(from.y, to.y) + (from.y - to.y) * 0.3, 1.5, -14), offset: 0.55, easing: "cubic-bezier(.5,0,.8,.6)" },
    { transform: spot(to.x, to.y, 1, 0) },
  ], { duration: 330 }).finished.finally(() => svg.remove());
}

// One line of text that takes keys, as a text box with the keyboard on would.
class Line {
  constructor(el) { this.el = el; this.flight = 0; this.clear(); }
  clear() { this.done = false; this.words = []; this.keys = ""; this.start = ""; this.shown = ""; }
  draw() {
    const span = (text, cls) => { const s = document.createElement("span"); s.textContent = text; s.className = cls; return s; };
    const parts = this.words.flatMap(w => [span(w.text, w.lang), " "]);
    if (this.shown) parts.push(span(this.shown, "vi now"));
    this.el.replaceChildren(...parts, ...(this.done ? [] : [span("", "caret")]));
    this.fit();
  }
  // Long text gets smaller, so it always fits above the keyboard.
  fit() {
    const box = this.el.parentElement, max = parseFloat(getComputedStyle(box).maxHeight);
    if (!max) return;
    let scale = 1;
    this.el.style.fontSize = "";
    while (this.el.offsetHeight > max + 1 && scale > 0.35) { scale -= 0.07; this.el.style.fontSize = scale + "em"; }
  }
  letter(at) {
    const node = $(".now", this.el)?.firstChild;
    if (!node) return null;
    const range = document.createRange(); range.setStart(node, Math.min(at, node.length - 1)); range.setEnd(node, Math.min(at + 1, node.length));
    return range.getBoundingClientRect();
  }
  type(key, quick) {
    this.flight++;
    if (key === "back") {
      if (this.shown) { this.shown = this.start = this.shown.slice(0, -1); this.keys = ""; }
      else if (this.words.length) { this.shown = this.start = this.words.pop().text; this.keys = ""; }
    } else if (key === "enter") { this.clear(); }
    else if (key === " ") {
      if (this.keys) this.words.push(finish(this.keys, this.start, this.words));
      else if (this.shown) this.words.push(finish("", this.shown, this.words));
      this.keys = this.start = this.shown = "";
    } else {
      const before = this.shown;
      this.keys += key; this.shown = telex(this.keys, this.start);
      const mark = added(before, this.shown);
      if (mark && board && !quick && !still.matches) {
        // The letter changes when the mark lands, or at once if another key comes first.
        const flight = this.flight, next = this.shown;
        this.shown = before; this.draw(); this.shown = next;
        fly(mark.name, key, this.letter(mark.at), "var(--cream)").then(() => { if (flight === this.flight) this.draw(); });
        return;
      }
    }
    this.draw();
  }
}

// The first screen: a demo types until the visitor does.
const live = new Line($("#live")), scripts = JSON.parse($("#live").dataset.lines), toggle = $("#toggle");
let run = 0, script = 0, paused = false, idle;
async function demo(from) {
  clearTimeout(idle);
  const me = ++run, on = () => me === run && !document.hidden && inView === 0;
  toggle.setAttribute("aria-pressed", "false");
  for (script = from; me === run; script = (script + 1) % scripts.length) {
    while (me === run && !on()) await wait(300);
    if (me !== run) return;
    live.clear(); live.draw(); await wait(450);
    for (const key of scripts[script]) { if (!on()) break; board?.press(key); live.type(key); await wait(key === " " ? 210 : 125); }
    await wait(2600);
  }
}
function stop() { run++; clearTimeout(idle); toggle.setAttribute("aria-pressed", "true"); }
let own = false;
function visitor(key) {
  board?.press(key);
  if (inView !== 0) return;
  if (key === "play") { own = paused = false; demo(0); return; }
  if (!own) { stop(); own = true; live.clear(); live.draw(); }
  if (key !== "globe") live.type(key);
  clearTimeout(idle); idle = setTimeout(() => { if (!still.matches && !paused) { own = false; demo(1); } }, 30000);
}
toggle.addEventListener("click", () => { if (toggle.getAttribute("aria-pressed") === "true") { own = paused = false; demo(script); } else { paused = true; stop(); } });
addEventListener("keydown", e => {
  if (e.metaKey || e.ctrlKey || e.altKey || inView !== 0) return;
  // The letter comes from the visitor's own layout. An input method hides it, so there the key's place decides.
  const hidden = e.key.length > 1 || e.key > "\x7f", letter = /^[a-z]$/i.test(e.key) ? e.key : hidden && /^Key[A-Z]$/.test(e.code) ? e.code[3] : "";
  const key = letter.toLowerCase() || { Space: " ", Backspace: "back", Enter: "enter" }[e.code];
  // Space, Enter and Backspace keep their usual jobs until the visitor has typed a letter.
  if (!key || (key.length > 1 || key === " ") && (!own || e.target.closest?.("a,button"))) return;
  e.preventDefault();
  if (letter) document.activeElement?.blur?.();
  visitor(key);
});

// The accent keys: each one is pressed once and its mark lands on an "a".
const five = $$("#tones .tone");
async function tones(me) {
  const show = (t, text) => $("b", t).textContent = text, done = t => telex("a" + t.dataset.key);
  five.forEach(t => show(t, "a"));
  await wait(600);
  for (const t of five) {
    if (me !== scene) break;
    const key = t.dataset.key, range = document.createRange(); range.selectNodeContents($("b", t));
    board?.press(key);
    await fly(added("a", done(t)).name, key, range.getBoundingClientRect(), "var(--cream)");
    show(t, done(t)); await wait(240);
  }
  if (me === scene || inView !== 1) five.forEach(t => show(t, done(t)));
}
// The same four keys in two sentences, typed once.
const pair = $$("#same .line").map(el => new Line(el));
async function same(me) {
  pair.forEach(l => { l.clear(); l.done = true; l.draw(); });
  for (const l of pair) {
    l.done = false;
    for (const key of l.el.dataset.keys) { if (me === scene) { board?.press(key); l.type(key); await wait(key === " " ? 160 : 100); } }
    if (me !== scene) break;
    l.done = true; l.draw();
  }
  if (me !== scene && inView !== 2) pair.forEach(l => { l.clear(); l.done = true; for (const key of l.el.dataset.keys) l.type(key, true); });
}

const sections = $$("main > section");
let inView = 0, scene = 0;
function scrolled() {
  const h = innerHeight, tops = sections.map(s => s.offsetTop), y = scrollY + h * 0.5;
  let i = tops.findLastIndex(t => t <= y); if (i < 0) i = 0;
  const from = Math.max(tops.findLastIndex(t => t <= scrollY + 1), 0), size = (tops[from + 1] ?? tops[from] + h) - tops[from];
  const at = from + Math.min(Math.max((scrollY - tops[from]) / size, 0), 1), end = sections.length - 1, bottom = tops[end] + sections[end].offsetHeight;
  // In the last section the keyboard sits at the end of the text, so it scrolls with it.
  const up = from === end ? scrollY + h - bottom : Math.max(at - end + 1, 0) * Math.min(tops[end] + h - bottom, 0);
  board?.scrollTo(at, up);
  if (i === inView) return;
  inView = i; scene++;
  if (still.matches || paused) return;
  if (i === 1) tones(scene); if (i === 2) same(scene);
}
addEventListener("scroll", scrolled, { passive: true }); addEventListener("resize", () => { live.fit(); scrolled(); });

live.fit();
document.fonts.ready.then(() => live.fit());
import("./keyboard.js").then(async m => {
  marks = m.marks;
  board = await m.createKeyboard($("#keyboard"), { still, onKey: visitor });
  document.documentElement.classList.add("ready"); scrolled();
}).catch(() => document.documentElement.classList.add("flat")).finally(async () => {
  toggle.hidden = false;
  if (still.matches) { toggle.setAttribute("aria-pressed", "true"); return; }
  const me = run; await wait(1700);
  if (me === run && !own) demo(1);
});
