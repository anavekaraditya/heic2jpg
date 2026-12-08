/**
 * Sorting line: Dropline's pipeline as a little factory belt. Photos wait in
 * an inbox tray, pass under a sensor gate (the folder monitor), by a kiosk
 * whose dial counts what was done (the coordinator, with its ledger, the
 * dedupe index, across the belt), through a press that flattens each thick
 * HEIC into a thin JPEG, and onto the outbox pile. The belt never stops;
 * hovering a station slows it so a photo can be followed, and the station
 * under the pointer takes the bright edge. The slider is the belt's speed.
 */
const {
  Cam, clamp, facing, fit, proj, prism, rings, ringAt, unproj, seg, spring, stepS,
  circ, poly, disposer, mk, solid, put, place, pointer, register,
} = HL;

const BW = 22, BT = 10, XS = 0, XG = 52, XC = 100, XP = 148, XE = 200, L = XE - XS;
const N = 5, TX = 10, TY0 = 3, TY1 = 19, HEIC = 3.5, JPEG = 1.4, PILE = 3.2;

/** Every station: its world centre, the height to test the pointer at, and its read-out. */
const ST = [
  { key: "in", x: XS, y: BW / 2, z: BT, name: "source" },
  { key: "gate", x: XG, y: BW / 2, z: 24, name: "monitor · fs" },
  { key: "kiosk", x: XC, y: -22, z: 18, name: "scan · stable" },
  { key: "ledger", x: XC, y: BW + 24, z: 4, name: "index · dedupe" },
  { key: "press", x: XP, y: BW / 2, z: BT + 18, name: "convert · jpeg" },
  { key: "out", x: XE, y: BW / 2, z: BT, name: "output · jpg" },
];

function mount({ stage, svg, read }, value) {
  const bag = disposer();
  let speed = value;

  const C = Cam(45, 0.5, 1.62);
  fit(C, [[-14, -34, 0], [214, -34, 0], [-14, BW + 36, 0], [214, BW + 36, 0], [XP, -8, BT + 28], [XG, -7, 36]], 200, 166);
  const P = proj(C), front = facing(C);
  const block = (parent, x0, y0, x1, y1, z0, z1, r = 3, b = 1.2) => {
    const s = solid(parent), [ring, inner] = rings(x0, y0, x1, y1, r, b);
    put(s, prism(P, front, ring, inner, z0, z1));
    return s;
  };
  const tilePaths = (x, z, t) => {
    const [ring, inner] = rings(x - TX, TY0, x + TX, TY1, 2.2, 0.9);
    return prism(P, front, ring, inner, z, z + t);
  };

  const g = mk("g", {}, svg);
  const parts = {};
  // far side, back to front: the kiosk and its dial, the dashed link to the ledger, the gate's far post, the press's far leg
  parts.kiosk = [block(g, XC - 14, -34, XC + 14, -10, 0, 26, 4, 1.6)];
  const dial = circ(7, 8).map((q) => mk("circle", { r: 1.3, class: "dot off" }, g));
  dial.forEach((el, k) => place(el, P(XC + 7 * Math.cos((k / 8) * 2 * Math.PI), -22 + 7 * Math.sin((k / 8) * 2 * Math.PI), 26)));
  mk("path", { d: seg(P(XC, -10, 0), P(XC, BW + 14, 0)), class: "nf dash" }, g);
  parts.gate = [block(g, XG - 3, -7, XG + 3, -2, 0, 32, 1.5, 0.6)];
  parts.press = [block(g, XP - 14, -8, XP + 14, -3, 0, BT + 12, 1.5, 0.6)];

  // the inbox and outbox pedestals, the belt, and the moving slats drawn on it
  parts.in = [block(g, -14, -3, 14, BW + 3, 0, BT, 4, 1.4)];
  parts.out = [block(g, XE - 14, -3, XE + 14, BW + 3, 0, BT, 4, 1.4)];
  block(g, 14, 0, XE - 14, BW, 3, BT, 3, 1.2);
  const slats = mk("path", { class: "nf lo" }, g);
  // a photo waiting in the inbox, and the pile of JPEGs in the outbox
  put(solid(g), tilePaths(XS, BT, HEIC));
  [0, 1, 2].forEach((k) => put(solid(g), tilePaths(XE + (k % 2 ? 1.5 : -1) * (k ? 1 : 0), BT + k * PILE / 2, JPEG)));

  // the photos riding the belt, spaced evenly; they never pass each other
  const lane = mk("g", {}, g);
  const tiles = Array.from({ length: N }, (_, i) => ({ p: (i * L) / N, s: solid(lane), last: "" }));

  // near side and overhead, back to front: the press's ram and body, the gate's near post and bar, the ledger
  const ram = solid(g);
  parts.press.push(block(g, XP - 14, -8, XP + 14, BW + 8, BT + 12, BT + 28, 4, 1.6));
  parts.press.push(block(g, XP - 14, BW + 3, XP + 14, BW + 8, 0, BT + 12, 1.5, 0.6));
  parts.gate.push(block(g, XG - 3, BW + 2, XG + 3, BW + 7, 0, 32, 1.5, 0.6));
  parts.gate.push(block(g, XG - 3, -7, XG + 3, BW + 7, 30, 36, 1.5, 0.6));
  const eye = mk("circle", { r: 1.4, class: "dot m" }, g);
  place(eye, P(XG, BW / 2, 30));
  parts.ledger = [block(g, XC - 12, BW + 14, XC + 12, BW + 34, 0, 3, 2, 0.8), block(g, XC - 10.5, BW + 15, XC + 11.5, BW + 33, 3, 7, 1.5, 0.8)];

  /** The kiosk's dial: one lit dot steps round each time a photo leaves the press. */
  const showDial = () => dial.forEach((el, k) => el.setAttribute("class", k === done % 8 ? "dot m" : "dot off"));
  const rate = spring(speed);
  let done = 3, ramDrop = -1, slatOff = 0;
  const lit = (key) => parts[key].forEach((s) => s.sil.classList.toggle("hi", key !== null));
  const B = register(stage, (dt) => {
    const moving = stepS(rate, dt);
    const dx = rate.x * dt;
    slatOff = (slatOff + dx) % 16;
    let near = 99;
    tiles.forEach((t) => {
      const before = t.p < XP - XS;
      t.p += dx;
      if (t.p >= L) { t.p -= L; lane.prepend(t.s.g); }
      if (before && t.p >= XP - XS) { done++; showDial(); }
      const x = XS + t.p, thick = x < XP ? HEIC : JPEG;
      const z = BT + clamp((x - (XE - 14)) / 14, 0, 1) * PILE;
      near = Math.min(near, Math.abs(x - XP));
      const key = `${x.toFixed(1)}|${thick}|${z.toFixed(2)}`;
      if (key !== t.last) { put(t.s, tilePaths(x, z, thick)); t.last = key; }
    });
    let d = "";
    for (let x = 14 + 4 + slatOff; x < XE - 18; x += 16) d += seg(P(x, 2, BT), P(x, BW - 2, BT));
    slats.setAttribute("d", d);
    const drop = clamp(1 - near / 12, 0, 1) * (BT + 12 - (BT + HEIC) - 0.5);
    if (Math.abs(drop - ramDrop) > 0.01) { ramDrop = drop; const [r, i] = rings(XP - 8, 3, XP + 8, BW - 3, 2, 0.8); put(ram, prism(P, front, r, i, BT + 12 - 3 - drop, BT + 12)); }
    return moving || rate.x > 0;
  });
  bag.add(B.unregister);
  showDial();

  // the rest mark: the press, where the conversion happens
  let act = null;
  lit("press");
  /** The station nearest the pointer, each tested at its own resting height, so a tall one is picked by its top. */
  function hit([sx, sy]) {
    let best = null, bd = 30;
    for (const s of ST) {
      const [wx, wy] = unproj(C, sx, sy, s.z);
      const d = Math.hypot(wx - s.x, wy - s.y);
      if (d < bd) { bd = d; best = s; }
    }
    return best;
  }
  function choose(s) {
    const key = s ? s.key : null;
    if (key === act) return;
    Object.keys(parts).forEach((k) => parts[k].forEach((p) => p.sil.classList.remove("hi")));
    act = key;
    if (key) lit(key); else lit("press");
    rate.t = s ? speed * 0.2 : speed;
    read.textContent = s ? s.name : "rest";
    B.wake();
  }

  bag.add(pointer(stage, { move: (p) => choose(hit(p)), leave: () => choose(null) }));
  bag.add(() => svg.replaceChildren());
  read.textContent = "rest";

  return {
    set: (v) => { speed = v; rate.t = act ? v * 0.2 : v; B.wake(); },
    destroy: bag.dispose,
  };
}

hairline({
  name: "sorting-line",
  means: "Dropline as a belt: HEIC photos pass a sensor gate and a counting kiosk, and a press flattens each into a JPEG.",
  rules: [1, 4, 5, 8, 10],
  range: [10, 22, 40],
  tour: [[147, 104], [239, 121], [162, 180], [256, 154], [316, 209], null],
  mount,
});
