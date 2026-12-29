// The keyboard's typing rules for the web page: a port of Sources/Telex.swift and the word choice in
// Sources/InputController.swift. The page has no macOS word lists, so words.js holds the answers for common words.
import { english, dropped, alone, vietnamese, both } from "./words.js";

const tones = { a: "aáàảãạ", ă: "ăắằẳẵặ", â: "âấầẩẫậ", e: "eéèẻẽẹ", ê: "êếềểễệ", i: "iíìỉĩị", o: "oóòỏõọ", ô: "ôốồổỗộ", ơ: "ơớờởỡợ", u: "uúùủũụ", ư: "ưứừửữự", y: "yýỳỷỹỵ" };
const set = text => new Set(text.split(" "));
const toneKeys = { s: 1, f: 2, r: 3, x: 4, j: 5, z: 0 };
const onsets = set(" b c ch d đ g gh gi h k kh l m n ng ngh nh p ph q qu r s t th tr v x");
const codas = set(" c ch m n ng nh p t");
const hats = { a: "â", e: "ê", o: "ô" }, horns = { a: "ă", o: "ơ", u: "ư" };
const flat = { ă: "a", â: "a", ê: "e", ô: "o", ơ: "o", ư: "u" };
const nuclei = set("a ă â e ê i o ô ơ u ư y ai ao au ay âu ây eo êu ia iê iu oa oă oe oi ôi ơi oo ua uâ uê ui uô uơ uy ưa ưi ưu ươ yê iêu yêu oai oao oay oeo uây uôi uya uyê uyu ươi ươu");
const noEnding = set("ai ao au ay âu ây eo êu ia iu oi ôi ơi ui ưi ưu ua ưa iêu yêu oai oao oay oeo uây uôi uya uyu ươi ươu");
const needsEnding = set("ă â iê yê uyê uô ươ uâ oă oo");
const plain = v => [...v].map(c => flat[c] ?? c).join("");
const plainNuclei = new Set([...nuclei].map(plain));
const isPlain = w => /^[\x00-\x7f]*$/.test(w);
const bases = list => list.map(l => l.base).join("");

function split(c) {
  for (const base in tones) { const t = tones[base].indexOf(c); if (t >= 0) return [base, t]; }
  return [c, 0];
}
const isVowel = c => split(c)[0] in tones;

function parse(word) {
  let tone = 0;
  const ls = [...word].map(ch => {
    const low = ch.toLowerCase(), [base, t] = split(low);
    if (t) tone = t;
    return { base, upper: ch !== low };
  });
  let i = 0; while (i < ls.length && !isVowel(ls[i].base)) i++;
  let j = i; while (j < ls.length && isVowel(ls[j].base)) j++;
  const s = { onset: ls.slice(0, i), vowels: ls.slice(i, j), coda: ls.slice(j), tone }, o = bases(s.onset);
  if (s.vowels.length > 1 && ((o === "q" && s.vowels[0].base === "u") || (o === "g" && s.vowels[0].base === "i"))) s.onset.push(s.vowels.shift());
  if (!onsets.has(bases(s.onset)) || !codas.has(bases(s.coda)) || s.vowels.length > 3) return null;
  return !s.vowels.length && s.coda.length ? null : s;
}
function possible(word) {
  const s = parse(word);
  if (!s) return false;
  const v = bases(s.vowels), coda = bases(s.coda);
  if (v && !plainNuclei.has(plain(v))) return false;
  if (coda && noEnding.has(v)) return false;
  return !(["c", "ch", "p", "t"].includes(coda) && [2, 3, 4].includes(s.tone));
}
function complete(word) {
  if (!possible(word)) return false;
  const s = parse(word), v = bases(s.vowels);
  return nuclei.has(v) && !(!s.coda.length && needsEnding.has(v));
}
function tonePosition(s) {
  const v = s.vowels.map(l => l.base);
  if (!v.length) return -1;
  for (let k = v.length - 1; k >= 0; k--) if ("ăâêôơư".includes(v[k])) return k;
  if (v.length === 1) return 0;
  if (s.coda.length || v.length === 3) return v.length === 3 ? 1 : v.length - 1;
  return ["oa", "oe", "uy"].includes(v.join("")) ? 1 : 0;
}
function render(s) {
  for (let k = 0; k < s.vowels.length - 1; k++) {
    const pair = s.vowels[k].base + s.vowels[k + 1].base;
    if (pair === "ưo" || (pair === "uơ" && s.coda.length)) { s.vowels[k].base = "ư"; s.vowels[k + 1].base = "ơ"; break; }
  }
  const at = tonePosition(s) < 0 ? -1 : s.onset.length + tonePosition(s);
  return [...s.onset, ...s.vowels, ...s.coda].map((l, k) => {
    const c = k === at ? tones[l.base][s.tone] : l.base;
    return l.upper ? c.toUpperCase() : c;
  }).join("");
}
function apply(word, key) {
  const asTyped = word + key, k = key.toLowerCase(), s = parse(word);
  if (!s) return asTyped;
  const v = s.vowels;
  if (k in toneKeys) {
    const t = toneKeys[k];
    if (!v.length || (t === 0 && s.tone === 0)) return asTyped;
    if (s.tone === t) { s.tone = 0; return render(s) + key; }
    s.tone = t;
    return render(s);
  }
  if (k === "d" && s.onset.length && "dđ".includes(s.onset[0].base)) {
    const undo = s.onset[0].base === "đ";
    s.onset[0].base = undo ? "d" : "đ";
    return render(s) + (undo ? key : "");
  }
  if (k in hats) {
    const n = v.findLastIndex(l => l.base === k || l.base === hats[k]);
    if (n >= 0) {
      if (v[n].base === hats[k]) { v[n].base = k; return render(s) + key; }
      v[n].base = hats[k];
      return render(s);
    }
  }
  if (k === "w") {
    for (let n = 0; n < v.length - 1; n++) {
      if ("uư".includes(v[n].base) && "oơ".includes(v[n + 1].base) && !(v[n].base === "ư" && v[n + 1].base === "ơ")) {
        v[n].base = "ư"; v[n + 1].base = "ơ"; return render(s);
      }
    }
    if (v.some(l => "ăơư".includes(l.base))) {
      v.forEach(l => { if ("ăơư".includes(l.base)) l.base = flat[l.base]; });
      return render(s) + key;
    }
    if (bases(v) === "ua" && !s.coda.length && bases(s.onset) !== "q") { v[0].base = "ư"; return render(s); }
    const n = v.findLastIndex(l => l.base in horns);
    if (n >= 0) { v[n].base = horns[v[n].base]; return render(s); }
    if (!v.length && !s.coda.length) { v.push({ base: "ư", upper: key !== k }); return render(s); }
    return asTyped;
  }
  const next = parse(asTyped);
  return next && next.tone ? render(next) : asTyped;
}

/** The word on screen after these keys. `finished` is true once the word ends. */
export function telex(keys, start = "", finished = false) {
  let w = start;
  const low = keys.toLowerCase();
  for (let i = 0; i < keys.length; i++) {
    if (i && low[i] === "w" && low[i - 1] === "w" && (i < 2 || !"aou".includes(low[i - 2]))) return start + keys.slice(0, i) + keys.slice(i + 1);
    w = apply(w, keys[i]);
    if (!isPlain(w) && !possible(w)) return start + keys;
  }
  return finished && !isPlain(w) && !complete(w) ? start + keys : w;
}

/** "en" or "vi" for a finished word, for its colour on the page. */
export function language(word, before = []) {
  const low = word.toLowerCase();
  if (!isPlain(low)) return "vi";
  if (vietnamese.has(low)) return "vi";
  if (both.has(low) || low.length === 1) return before.length ? before.at(-1).lang : "en";
  return english.has(low) || !complete(low) ? "en" : "vi";
}

/** Ends a word: `before` is the list of finished words as { text, lang }. Returns { text, lang }. */
export function finish(keys, start, before = []) {
  let text = telex(keys, start, true);
  if (text !== keys && !start) {
    const low = keys.toLowerCase();
    const lost = isPlain(text) && !["as", "of", "his", "bus", "its"].includes(text.toLowerCase());
    if (lost ? dropped.has(low) : meantEnglish(low, before.slice(-5))) text = keys;
  }
  return { text, lang: language(text, before) };
}
// macOS judges the last five words with its language detector. Here the nearest words vote, and a tie goes to
// the answer macOS gives for the word alone.
function meantEnglish(low, before) {
  if (!alone.has(low)) return false;
  const score = before.reduce((sum, w) => sum + (w.lang === "en" ? 1 : -1), 0);
  return score > 0 || (score === 0 && alone.get(low));
}
