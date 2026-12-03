#!/usr/bin/env node
/*
  Gera TycoonDoGrau.rbxlx a partir de default.project.json + src/,
  seguindo as mesmas regras de arquivos do Rojo:

    pasta                 -> Folder
    pasta/init.server.lua -> a pasta vira Script (filhos dentro)
    pasta/init.client.lua -> a pasta vira LocalScript
    pasta/init.lua        -> a pasta vira ModuleScript
    x.server.lua          -> Script
    x.client.lua          -> LocalScript
    x.lua                 -> ModuleScript

  Uso (na pasta do projeto):
    node tools/build-place.js            -> TycoonDoGrau.rbxlx
    node tools/build-place.js saida.rbxlx

  Sem dependências: só Node.js.
*/

const fs = require("fs");
const path = require("path");

const root = path.resolve(__dirname, "..");
const project = JSON.parse(fs.readFileSync(path.join(root, "default.project.json"), "utf8"));
const outFile = path.resolve(root, process.argv[2] || "TycoonDoGrau.rbxlx");

let nextRef = 0;
const stats = { Script: 0, LocalScript: 0, ModuleScript: 0, Folder: 0 };

function escapeXml(s) {
  return String(s).replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;").replace(/"/g, "&quot;");
}

function cdata(s) {
  // "]]>" não pode aparecer dentro de CDATA: divide em dois blocos
  return "<![CDATA[" + s.replace(/]]>/g, "]]]]><![CDATA[>") + "]]>";
}

function propertyXml(name, value) {
  if (typeof value === "boolean") return `<bool name="${name}">${value}</bool>`;
  if (typeof value === "number") return `<double name="${name}">${value}</double>`;
  if (typeof value === "string") return `<string name="${name}">${escapeXml(value)}</string>`;
  throw new Error(`Tipo de propriedade não suportado: ${name}`);
}

// Nó intermediário: { className, name, source?, properties, children[] }
function scriptClassFor(fileName) {
  if (fileName.endsWith(".server.lua") || fileName.endsWith(".server.luau")) return "Script";
  if (fileName.endsWith(".client.lua") || fileName.endsWith(".client.luau")) return "LocalScript";
  if (fileName.endsWith(".lua") || fileName.endsWith(".luau")) return "ModuleScript";
  return null;
}

function stripExt(fileName) {
  return fileName.replace(/(\.server|\.client)?\.luau?$/, "");
}

function fromPath(absPath, name) {
  const st = fs.statSync(absPath);
  if (st.isFile()) {
    const cls = scriptClassFor(path.basename(absPath));
    if (!cls) return null;
    return { className: cls, name, source: fs.readFileSync(absPath, "utf8"), properties: {}, children: [] };
  }

  const entries = fs.readdirSync(absPath).sort();
  const initFile = entries.find((e) => /^init(\.server|\.client)?\.luau?$/.test(e));
  const node = initFile
    ? { className: scriptClassFor(initFile), name, source: fs.readFileSync(path.join(absPath, initFile), "utf8"), properties: {}, children: [] }
    : { className: "Folder", name, properties: {}, children: [] };

  for (const entry of entries) {
    if (entry === initFile) continue;
    const full = path.join(absPath, entry);
    const isDir = fs.statSync(full).isDirectory();
    const child = fromPath(full, isDir ? entry : stripExt(entry));
    if (child) node.children.push(child);
  }
  return node;
}

function fromTree(name, def, isTopLevel) {
  let node;
  if (def.$path) {
    node = fromPath(path.join(root, def.$path), name);
    if (def.$className) node.className = def.$className;
  } else {
    node = {
      className: def.$className || (isTopLevel ? name : "Folder"),
      name,
      properties: {},
      children: [],
    };
  }
  Object.assign(node.properties, def.$properties || {});
  for (const key of Object.keys(def)) {
    if (key.startsWith("$")) continue;
    node.children.push(fromTree(key, def[key], false));
  }
  return node;
}

function toXml(node, indent) {
  const pad = "  ".repeat(indent);
  if (stats[node.className] !== undefined) stats[node.className]++;
  const lines = [];
  lines.push(`${pad}<Item class="${node.className}" referent="RBX${(nextRef++).toString(16).toUpperCase().padStart(8, "0")}">`);
  lines.push(`${pad}  <Properties>`);
  lines.push(`${pad}    <string name="Name">${escapeXml(node.name)}</string>`);
  if (node.source !== undefined) {
    lines.push(`${pad}    <ProtectedString name="Source">${cdata(node.source)}</ProtectedString>`);
  }
  for (const [k, v] of Object.entries(node.properties)) {
    lines.push(`${pad}    ${propertyXml(k, v)}`);
  }
  lines.push(`${pad}  </Properties>`);
  for (const child of node.children) lines.push(toXml(child, indent + 1));
  lines.push(`${pad}</Item>`);
  return lines.join("\n");
}

const tree = project.tree;
const services = Object.keys(tree).filter((k) => !k.startsWith("$"));

const parts = [
  '<roblox xmlns:xmime="http://www.w3.org/2005/05/xmlmime" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xsi:noNamespaceSchemaLocation="http://www.roblox.com/roblox.xsd" version="4">',
];
for (const service of services) {
  parts.push(toXml(fromTree(service, tree[service], true), 1));
}
parts.push("</roblox>");

fs.writeFileSync(outFile, parts.join("\n") + "\n", "utf8");
console.log(`Gerado: ${path.relative(root, outFile)}`);
console.log(`  ${stats.Script} Script, ${stats.LocalScript} LocalScript, ${stats.ModuleScript} ModuleScript, ${stats.Folder} Folder`);
