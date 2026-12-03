#!/usr/bin/env node
/*
  Simulador da barra de equilíbrio do grau.
  Usa os números de src/shared/Config/Economy.lua e o MESMO modelo do
  client/Controllers/WheelieController.lua (se mudar um, mude o outro).

  Uso:
    node tools/sim-grau.js                          valores atuais
    node tools/sim-grau.js '{"Lift":3,"Drop":2.5}'  testar outros valores sem editar o Lua

  Mostra:
    1. Tempos básicos (quanto demora para entrar no verde, para cair segurando...)
    2. "Jogadores-robô" com reflexo lento/médio/rápido tentando ficar na zona
       verde (seguro) ou vermelha (arriscado): taxa de queda e grana por grau.
*/
const cfg = require("./lua-config");

const W = cfg.wheelie();
const DT = 1 / 60;

// ---- modelo (espelho do WheelieController.step) ----
function step(s, held, stability, autoBalance) {
  const instScale = autoBalance ? W.AutoBalanceInstabilityScale : 1;
  const damping = W.Damping + (autoBalance ? W.AutoBalanceDampingBonus : 0);
  let accel = 0;
  if (held) accel = W.Lift;
  else if (s.angle > 0) accel = -W.Drop;
  if (s.angle > W.BalancePoint) {
    accel += (s.angle - W.BalancePoint) * W.Instability * instScale / stability;
  }
  s.vel += accel * DT;
  s.vel *= Math.max(0, 1 - damping * DT);
  s.angle += s.vel * DT;
  if (s.angle >= W.CrashAt) return "crash";
  if (s.angle <= 0) {
    s.angle = 0;
    s.vel = Math.max(s.vel, 0);
  }
  return null;
}

function zone(a) {
  return a < W.GreenStart ? 0 : a < W.RedStart ? 1 : 2;
}

// ---- 1. tempos básicos ----
function basics(stability, autoBalance) {
  const s = { angle: 0, vel: 0 };
  let t = 0, tGreen = null, tRed = null, tCrash = null;
  while (t < 10) {
    t += DT;
    if (step(s, true, stability, autoBalance) === "crash") { tCrash = t; break; }
    if (tGreen === null && zone(s.angle) >= 1) tGreen = t;
    if (tRed === null && zone(s.angle) === 2) tRed = t;
  }
  // soltar ao entrar no vermelho: quanto tempo até a roda voltar ao chão?
  const s2 = { angle: 0, vel: 0 };
  let holding = true, t2 = 0, peak = 0, tLand = null;
  while (t2 < 10) {
    t2 += DT;
    if (holding && zone(s2.angle) === 2) holding = false;
    if (step(s2, holding, stability, autoBalance) === "crash") { tLand = "caiu"; break; }
    peak = Math.max(peak, s2.angle);
    if (!holding && s2.angle === 0) { tLand = t2; break; }
  }
  const f = (x) => (typeof x === "number" ? x.toFixed(2) + "s" : x === null ? "-" : x);
  return { tGreen, tRed, tCrash, peak, tLand,
    text: `verde em ${f(tGreen)} | vermelho em ${f(tRed)} | cai segurando em ${f(tCrash)} | solta no vermelho: pico ${peak.toFixed(2)}, aterrissa em ${f(tLand)}` };
}

// ---- 2. jogadores-robô ----
function randn() {
  return Math.sqrt(-2 * Math.log(Math.random() || 1e-9)) * Math.cos(2 * Math.PI * Math.random());
}

// Segura até ver o ponteiro passar do topo da faixa, solta até ver abaixo do fundo.
// "reaction" = atraso entre o que acontece e o que o jogador vê/reage.
function bot(reaction, band, duration, stability, autoBalance) {
  const s = { angle: 0, vel: 0 };
  const history = [];
  let holding = true, t = 0, combo = 0, cash = 0, inRed = 0;
  const delaySteps = Math.max(1, Math.round(reaction / DT));
  while (t < duration) {
    t += DT;
    history.push(s.angle);
    const seen = history[Math.max(0, history.length - delaySteps)] + randn() * 0.025;
    if (holding && seen >= band[1]) holding = false;
    else if (!holding && seen <= band[0]) holding = true;
    if (step(s, holding, stability, autoBalance) === "crash") return { crashed: true, t, cash: 0 };
    const z = zone(s.angle);
    if (z > 0) {
      combo += DT;
      const comboMult = Math.min(1 + combo * W.ComboGrowth, W.ComboMax);
      cash += W.BaseRate * W.ZoneMultiplier[z] * comboMult * DT;
      if (z === 2) inRed += DT;
    }
  }
  return { crashed: false, t, cash, inRed };
}

const PLAYERS = [["lento (0.25s)", 0.25], ["médio (0.15s)", 0.15], ["rápido (0.08s)", 0.08]];
function strategies() {
  return [["seguro (verde)", [W.GreenStart + 0.15, W.BalancePoint - 0.05]],
          ["arriscado (vermelho)", [W.RedStart, W.CrashAt - 0.1]]];
}

function botStats(stability, autoBalance, N = 300, DUR = 8) {
  const out = [];
  for (const [sname, band] of strategies()) {
    for (const [pname, reaction] of PLAYERS) {
      let crashes = 0, cash = 0, ok = 0;
      for (let i = 0; i < N; i++) {
        const r = bot(reaction * (0.8 + Math.random() * 0.4), band, DUR, stability, autoBalance);
        if (r.crashed) crashes++; else { ok++; cash += r.cash; }
      }
      out.push({ strategy: sname, player: pname, crashRate: crashes / N, cash: ok ? cash / ok : 0 });
    }
  }
  return out;
}

const CASES = [["Popinha (estab. 1.15)", 1.15, false], ["Tigre (estab. 0.9)", 0.9, false], ["Tigre + Grau Fácil", 0.9, true]];

if (require.main !== module) {
  module.exports = { W, basics, bot, botStats, CASES };
  return;
}

Object.assign(W, JSON.parse(process.argv[2] || "{}"));
console.log("Parâmetros:", JSON.stringify(Object.fromEntries(
  ["Lift", "Drop", "BalancePoint", "Instability", "Damping", "GreenStart", "RedStart"].map((k) => [k, W[k]]))));
for (const [label, stab, auto] of CASES) {
  console.log(`\n== ${label} ==`);
  console.log("  " + basics(stab, auto).text);
  for (const r of botStats(stab, auto)) {
    console.log(`  ${r.strategy.padEnd(22)} ${r.player.padEnd(15)} cai ${String(Math.round(100 * r.crashRate)).padStart(3)}%   grana em 8s (moto x1): ${r.cash ? "$" + r.cash.toFixed(0) : "-"}`);
  }
}
