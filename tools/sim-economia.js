#!/usr/bin/env node
/*
  Simulador da progressão: quanto tempo um jogador leva para liberar cada moto.
  Lê preços/renda de TycoonItems.lua, motos de Bikes.lua e o grau de Economy.lua
  (o ganho no grau vem dos jogadores-robô de tools/sim-grau.js).

  Uso:
    node tools/sim-economia.js
    node tools/sim-economia.js --detalhe     mostra cada compra do jogador médio

  Jogador-robô:
    - dá graus seguidos na avenida com a melhor moto que tem;
    - quando tem grana para o próximo item, volta para a oficina (gasta TRIP s) e compra
      tudo o que der, sempre o mais barato disponível primeiro;
    - a renda passiva da oficina entra o tempo todo.
  Metas (GDD / ETAPAS.md): 1ª moto nova em ~10 min, Tigre 800 em ~2 h (jogador médio).
*/
const cfg = require("./lua-config");
const grau = require("./sim-grau");

const ITEMS = cfg.items();
// Teste sem editar o Lua: node tools/sim-economia.js '{"Bancada":[400,1],"LiberaGC160":[2500]}'
//   (Id: [preço, renda/s])
const override = process.argv.find((a) => a.startsWith("{"));
if (override) {
  for (const [id, [price, income]] of Object.entries(JSON.parse(override))) {
    const it = ITEMS.find((x) => x.id === id);
    if (!it) throw new Error("Item desconhecido: " + id);
    if (price !== undefined) it.price = price;
    if (income !== undefined) it.income = income;
  }
}
const BIKES = cfg.bikes();
const TRIP = 25; // s para voltar à oficina, comprar e voltar à avenida
const GAP = 3; // s entre um grau e outro (acelerar de novo)
const CRASH_COST = 3 + 8; // ragdoll + andar até a moto / pedir outra

const PROFILES = [
  // nome, reflexo, estratégia, duração alvo do grau (s)
  { name: "casual", reaction: 0.25, strategy: "seguro", duration: 4 },
  { name: "médio", reaction: 0.15, strategy: "seguro", duration: 10 },
  { name: "bom", reaction: 0.08, strategy: "arriscado", duration: 12 },
];

// $/s na rua com moto x1 (média de muitas tentativas, contando quedas e pausas)
function streetRate(profile, stability) {
  const W = grau.W;
  const bands = {
    seguro: [W.GreenStart + 0.15, W.BalancePoint - 0.05],
    arriscado: [W.RedStart, W.CrashAt - 0.1],
  };
  const N = 400;
  let cash = 0, time = 0;
  for (let i = 0; i < N; i++) {
    const strat = profile.strategy === "misto" ? (i % 2 ? "seguro" : "arriscado") : profile.strategy;
    const r = grau.bot(profile.reaction * (0.8 + Math.random() * 0.4), bands[strat], profile.duration, stability, false);
    cash += r.cash;
    time += r.t + GAP + (r.crashed ? CRASH_COST : 0);
  }
  return cash / time;
}

function run(profile, detail) {
  const owned = new Set();
  const bikes = new Set(["Popinha50"]);
  const rates = {};
  let cash = cfg.startingCash(), t = 0, income = 0;
  const log = [];
  const bestBike = () => [...bikes].map((id) => BIKES[id]).sort((a, b) => b.mult - a.mult)[0];
  const available = () => ITEMS.filter((it) => !owned.has(it.id) && (!it.requires || owned.has(it.requires)))
    .sort((a, b) => a.price - b.price);

  while (owned.size < ITEMS.length && t < 12 * 3600) {
    const next = available()[0];
    const bike = bestBike();
    rates[bike.id] = rates[bike.id] || streetRate(profile, bike.stability);
    const perSec = rates[bike.id] * bike.mult + income;
    const need = Math.max(0, next.price - cash);
    const wait = need / perSec;
    t += wait + TRIP;
    cash += perSec * wait + income * TRIP;
    // compra tudo o que der nessa ida à oficina
    let bought = true;
    while (bought) {
      bought = false;
      for (const it of available()) {
        if (cash >= it.price) {
          cash -= it.price;
          owned.add(it.id);
          income += it.income;
          if (it.bike) bikes.add(it.bike);
          log.push({ t, id: it.id, price: it.price, bike: it.bike, income });
          bought = true;
          break;
        }
      }
    }
  }
  return log;
}

const fmt = (s) => {
  const m = Math.round(s / 60);
  return m < 60 ? `${m} min` : `${Math.floor(m / 60)}h${String(m % 60).padStart(2, "0")}`;
};

const results = PROFILES.map((p) => ({ p, log: run(p) }));
const bikeItems = ITEMS.filter((it) => it.bike);

console.log("Tempo de jogo até liberar cada moto:\n");
console.log("".padEnd(22) + results.map((r) => r.p.name.padStart(10)).join(""));
for (const it of bikeItems) {
  console.log(it.bike.padEnd(22) + results.map((r) => {
    const e = r.log.find((x) => x.id === it.id);
    return (e ? fmt(e.t) : "-").padStart(10);
  }).join(""));
}
console.log("Oficina completa".padEnd(22) + results.map((r) => fmt(r.log[r.log.length - 1].t).padStart(10)).join(""));

if (process.argv.includes("--detalhe")) {
  const r = results.find((x) => x.p.name === "médio");
  console.log("\nCompras do jogador médio:");
  for (const e of r.log) {
    console.log(`  ${fmt(e.t).padStart(6)}  ${e.id.padEnd(20)} $${String(e.price).padStart(7)}  renda passiva $${e.income}/s${e.bike ? "  -> " + e.bike : ""}`);
  }
}

console.log("\nGanho na rua ($/s, sem passes) por moto:");
console.log("".padEnd(22) + PROFILES.map((p) => p.name.padStart(10)).join(""));
for (const id of ["Popinha50", "GC160", "Fazerinha250", "XTrail300", "Tigre800"]) {
  const b = BIKES[id];
  console.log(id.padEnd(22) + PROFILES.map((p) => ("$" + (streetRate(p, b.stability) * b.mult).toFixed(1)).padStart(10)).join(""));
}
