#!/usr/bin/env node
/*
  Cola os IDs de Game Passes / Developer Products em src/shared/Config/Monetization.lua.

  Uso (na pasta do projeto):
    node tools/set-ids.js                               mostra o que já tem ID
    node tools/set-ids.js DoubleCash=123456 CashSmall=789012
    node tools/set-ids.js DoubleCash=https://www.roblox.com/game-pass/123456/2x-Cash
      (pode colar o link: o número é tirado dele)

  Nomes aceitos: DoubleCash AutoBalance VipBike ExhaustFire
                 CashSmall CashMedium CashLarge CashMega ServerBoost
  Depois rode: node tools/build-place.js
*/
const fs = require("fs");
const path = require("path");

const FILE = path.resolve(__dirname, "..", "src", "shared", "Config", "Monetization.lua");
const KEYS = ["DoubleCash", "AutoBalance", "VipBike", "ExhaustFire",
  "CashSmall", "CashMedium", "CashLarge", "CashMega", "ServerBoost"];

let text = fs.readFileSync(FILE, "utf8");

// Acha "Chave = {" e o primeiro "Id = <número>" depois dele
function locate(key) {
  const start = text.search(new RegExp("\\b" + key + " = \\{"));
  if (start < 0) throw new Error("Não achei " + key + " em Monetization.lua");
  const idRe = /Id = (\d+)/g;
  idRe.lastIndex = start;
  const m = idRe.exec(text);
  return { index: m.index, length: m[0].length, value: Number(m[1]) };
}

const args = process.argv.slice(2);
if (args.length === 0) {
  for (const key of KEYS) {
    const { value } = locate(key);
    console.log(`${key.padEnd(12)} ${value === 0 ? "-- falta" : value}`);
  }
  process.exit(0);
}

for (const arg of args) {
  const [key, raw] = arg.split("=");
  if (!KEYS.includes(key)) {
    console.error(`Nome desconhecido: ${key}. Use um destes: ${KEYS.join(", ")}`);
    process.exit(1);
  }
  const digits = (raw || "").match(/\d{4,}/);
  if (!digits) {
    console.error(`Não achei um ID numérico em "${raw}" (${key})`);
    process.exit(1);
  }
  const loc = locate(key);
  text = text.slice(0, loc.index) + "Id = " + digits[0] + text.slice(loc.index + loc.length);
  console.log(`${key}: ${loc.value} -> ${digits[0]}`);
}

fs.writeFileSync(FILE, text);
console.log("Salvo. Agora rode: node tools/build-place.js");
