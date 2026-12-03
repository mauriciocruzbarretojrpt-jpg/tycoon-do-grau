# Guia: Grupo, publicação e monetização

Passo a passo para fazer na sua conta Roblox. O código já está pronto: só faltam
os IDs que o Roblox gera quando você cria cada Pass e Produto.

## 1. Criar o Grupo (custa 100 Robux)
1. roblox.com → **Comunidades** (Groups) → **Criar comunidade**.
2. Nome, ícone e descrição (dá para trocar depois, menos o nome, que custa Robux).
3. Em **Configurar → Funções**, adicione o Dev 2 com uma função que tenha
   permissão de editar experiências.
4. Combinem por escrito a **% de reinvestimento** (GDD: 20-30% para anúncios e
   sponsors) e como dividir o resto. O Roblox paga a receita ao Grupo, e daí
   vocês distribuem por **Receita → Pagamentos**.

## 2. Publicar o jogo no Grupo
1. Abra `TycoonDoGrau.rbxlx` no Studio (o principal, **não** o `-teste-passes`).
2. **Arquivo → Publicar no Roblox como...** → **Criar nova experiência**.
3. Em **Criador**, escolha o **Grupo** (não sua conta pessoal), dê o nome e publique.
4. **Página inicial → Configurações do jogo → Segurança** → ligue
   **Enable Studio Access to API Services**. Isso faz o save funcionar no Studio.
5. Em **Configurações do jogo → Permissões**, deixe a experiência **Privada** até o
   lançamento.

## 3. Criar Game Passes e Developer Products
Em create.roblox.com → **Criações** → (filtro: o Grupo) → sua experiência →
**Monetização**.

### Game Passes (Monetização → Passes → Criar)
Depois de criar, abra o pass → **Vendas** → ligue **À venda** e coloque o preço.

| Chave (para o script) | Nome PT / EN | Descrição | Preço sugerido |
|---|---|---|---|
| `DoubleCash` | 2x Dinheiro / 2x Cash | Dobra os ganhos na oficina e na rua. | 249 R$ |
| `AutoBalance` | Grau Fácil / Easy Wheelie | Equilíbrio muito mais tranquilo. | 149 R$ |
| `VipBike` | Moto VIP / VIP Bike | Libera o Hornetão VIP logo de cara. | 299 R$ |
| `ExhaustFire` | Escape Só o Cano / Straight Pipe | Fogo no escapamento durante o grau. | 99 R$ |

### Developer Products (Monetização → Produtos de desenvolvedor → Criar)

| Chave | Nome PT / EN | Dá | Preço sugerido |
|---|---|---|---|
| `CashSmall` | Pacote Pequeno / Small Pack | $1.500 | 25 R$ |
| `CashMedium` | Pacote Médio / Medium Pack | $7.500 | 79 R$ |
| `CashLarge` | Pacote Grande / Large Pack | $30.000 | 199 R$ |
| `CashMega` | Pacote Mega / Mega Pack | $120.000 | 499 R$ |
| `ServerBoost` | Boost 2x no Servidor (15 min) / 2x Server Boost (15 min) | 2x para todos por 15 min | 79 R$ |

Os nomes em inglês entram em **Localização** (Configurações → Localização), ou
pela tabela de tradução automática do Roblox. A loja dentro do jogo já mostra
PT/EN sozinha.

## 4. Colar os IDs no projeto
Cada Pass e Produto tem um ID numérico (na página dele, ou no link). Na pasta do projeto:

```powershell
node tools/set-ids.js DoubleCash=111 AutoBalance=222 VipBike=333 ExhaustFire=444
```
```powershell
node tools/set-ids.js CashSmall=555 CashMedium=666 CashLarge=777 CashMega=888 ServerBoost=999
```
Pode colar o link no lugar do número (`VipBike=https://www.roblox.com/game-pass/333/...`).
Para ver o que ainda falta: `node tools/set-ids.js`.

Depois gere o jogo de novo e publique por cima:
```powershell
node tools/build-place.js
```
Abra o novo `TycoonDoGrau.rbxlx` → **Arquivo → Publicar no Roblox** (mesma experiência).

## 5. Testar as compras (sem gastar Robux)
No Studio, com API Services ligado, as compras abrem a janela normal mas são de
**teste**: não cobram nada.
- [ ] Loja mostra o preço real (ícone de Robux) e não "Em breve"
- [ ] Comprar cada pacote soma a grana; sair e voltar mantém (save)
- [ ] Boost: aviso para todos e grau/renda dobrando por 15 min
- [ ] Comprar cada pass: efeito na hora (passes de teste no Studio não ficam
      salvos; o teste definitivo é no jogo publicado, com conta alternativa)
- [ ] Output sem a linha `[Monetization] Sem ID`

## Arquivo de teste
`TycoonDoGrau-teste-passes.rbxlx` dá **todos os passes de graça no Studio**, só
para ver os efeitos. **Nunca publique esse arquivo.** O publicado é sempre o
`TycoonDoGrau.rbxlx` (gerado com `GiveAllPassesInStudio = false`).
