/*
  Lê os números das configs em Lua (src/shared/Config) sem precisar do Roblox.
  Só entende o formato simples usado nesses arquivos: chave = número / "texto".
*/
const fs = require("fs");
const path = require("path");

const CONFIG = path.resolve(__dirname, "..", "src", "shared", "Config");

function read(name) {
  return fs.readFileSync(path.join(CONFIG, name), "utf8");
}

// Pega o bloco "Nome = { ... }" (chaves balanceadas) a partir de um texto
function block(text, name) {
  const start = text.search(new RegExp("\\b" + name + "\\s*=\\s*\\{"));
  if (start < 0) throw new Error("Bloco não encontrado: " + name);
  let i = text.indexOf("{", start);
  let depth = 0;
  for (let j = i; j < text.length; j++) {
    if (text[j] === "{") depth++;
    else if (text[j] === "}" && --depth === 0) return text.slice(i, j + 1);
  }
  throw new Error("Bloco sem fim: " + name);
}

function num(text, key) {
  const m = text.match(new RegExp("\\b" + key + "\\s*=\\s*(-?[\\d.]+)"));
  return m ? Number(m[1]) : undefined;
}

function str(text, key) {
  const m = text.match(new RegExp("\\b" + key + '\\s*=\\s*"([^"]*)"'));
  return m ? m[1] : undefined;
}

function wheelie() {
  const w = block(read("Economy.lua"), "Wheelie");
  const keys = ["BaseRate", "ComboGrowth", "ComboMax", "MinSpeed", "MaxPitchDegrees", "Lift", "Drop",
    "BalancePoint", "Instability", "Damping", "GreenStart", "RedStart", "CrashAt",
    "AutoBalanceInstabilityScale", "AutoBalanceDampingBonus"];
  const out = {};
  for (const k of keys) out[k] = num(w, k);
  const zones = block(w, "ZoneMultiplier");
  out.ZoneMultiplier = {
    1: Number(zones.match(/\[1\]\s*=\s*([\d.]+)/)[1]),
    2: Number(zones.match(/\[2\]\s*=\s*([\d.]+)/)[1]),
  };
  return out;
}

function bikes() {
  const text = block(read("Bikes.lua"), "List");
  const out = {};
  const re = /\n\t(\w+) = \{([\s\S]*?)\n\t\},/g;
  let m;
  while ((m = re.exec(text))) {
    const body = m[2];
    out[m[1]] = {
      id: m[1],
      maxSpeed: num(body, "MaxSpeed"),
      accel: num(body, "Acceleration"),
      turn: num(body, "TurnSpeed"),
      mult: num(body, "WheelieMult"),
      stability: num(body, "Stability"),
      vip: /VipOnly\s*=\s*true/.test(body),
    };
  }
  return out;
}

function items() {
  const text = read("TycoonItems.lua");
  const out = [];
  const re = /\{\s*\n\s*Id = "([^"]+)"([^\n]*)/g;
  let m;
  while ((m = re.exec(text))) {
    const line = m[2];
    out.push({
      id: m[1],
      price: num(line, "Price"),
      requires: str(line, "Requires"),
      income: num(line, "Income") || 0,
      bike: str(line, "UnlocksBike"),
    });
  }
  return out;
}

function startingCash() {
  return num(read("Economy.lua"), "StartingCash");
}

module.exports = { wheelie, bikes, items, startingCash };
