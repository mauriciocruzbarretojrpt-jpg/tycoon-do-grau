# Tycoon do Grau — código do MVP (Dev 1)

Base em Luau dos sistemas do MVP do GDD: oficina (tycoon), motos arcade, barra de
equilíbrio do grau com multiplicador e queda ragdoll, DataStore, Game Passes e
tradução PT/EN. Tudo roda **com peças placeholder**: o Dev 2 troca pela arte final
sem mexer no código (veja "Trocando a arte").

## Como abrir no Roblox Studio

### Jeito rápido (sem instalar nada)

```powershell
node tools/build-place.js
```

Gera `TycoonDoGrau.rbxlx`: abra com dois cliques no Studio e aperte Play.
Toda vez que mudar algo em `src/`, rode de novo e reabra o arquivo.

### Jeito de desenvolvimento (Rojo, sincroniza ao vivo)

1. Instale o [Rokit](https://github.com/rojo-rbx/rokit) e, nesta pasta, rode:
   ```powershell
   rokit install
   ```
2. No Studio, instale o plugin do Rojo (Plugins → Manage Plugins, ou `rojo plugin install`).
3. Nesta pasta:
   ```powershell
   rojo serve
   ```
4. No Studio abra um *Baseplate* novo → plugin Rojo → **Connect**.
5. **Game Settings → Security → Enable Studio Access to API Services** (para o DataStore
   funcionar no Studio; sem isso o jogo roda, só não salva).
6. Play. Se não houver mapa, um mapa placeholder é criado (avenida + 6 terrenos).

## Como jogar (teste)

- Você nasce no seu terreno. Pise nos **botões verdes** para comprar itens da oficina;
  botões **laranja** liberam motos.
- **Garagem** → *Pilotar* coloca você na moto na avenida.
- WASD / analógico para pilotar. **Segure GRAU** (botão vermelho, `Shift`/`E` no PC,
  `X`/`R1` no controle) acima da velocidade mínima para empinar.
  - Zona verde: ganha. Zona vermelha: ganha 2,5x. Passou do topo: **cai** e perde o combo.
  - Solte o botão para descer; quando a roda volta ao chão o combo é pago.

## Estrutura

```
src/
  shared/                       (ReplicatedStorage.Shared)
    Config/Bikes.lua            motos: velocidade, multiplicador, estabilidade
    Config/TycoonItems.lua      20 itens da oficina: preço, renda, posição, requisito
    Config/Economy.lua          TODO o balanceamento (grau, combo, autosave)
    Config/Monetization.lua     IDs de Game Passes e Developer Products
    Locale.lua                  textos PT-BR / EN
    Format.lua, Remotes.lua
  server/                       (ServerScriptService.Server)
    init.server.lua             liga os serviços em ordem
    Services/DataService        DataStore com retentativa, trava de sessão, autosave
    Services/MonetizationService passes, produtos, recibos sem duplicar, boost do servidor
    Services/TycoonService      terrenos, botões, renda passiva
    Services/BikeService        monta a moto arcade, posse de rede, ejetar
    Services/WheelieService     calcula o dinheiro do grau NO SERVIDOR + queda
    Services/Ragdoll, MapBuilder
  client/                       (StarterPlayerScripts.Client)
    Controllers/BikeController  pilotagem + ângulo visual de todas as motos
    Controllers/WheelieController barra de equilíbrio (pêndulo invertido arcade)
    Controllers/HUD             grana, barra, botão GRAU, garagem, loja, avisos
    Controllers/ButtonLabels    nome/preço dos botões no idioma do jogador
    Controllers/RagdollClient
```

### Decisões importantes

- **Sem física real de duas rodas** (regra de ouro do GDD): a moto é uma caixa com duas
  esferas sem atrito, `LinearVelocity` no plano horizontal e `AlignOrientation` para
  ficar em pé. O grau é **só visual** (gira o `PivotWeld` no eixo traseiro), então não
  capota nem buga no celular.
- **Dinheiro do grau é do servidor.** O cliente só diz "estou na zona X"; o servidor mede
  o tempo, confere se o jogador está na própria moto e rápido o bastante. Um exploiter no
  máximo fica sempre na zona vermelha (teto de ganho por segundo).
- **Save seguro:** se o DataStore falhar ao carregar, o jogador é expulso em vez de jogar
  zerado e sobrescrever o save bom. Compras de Robux só são confirmadas depois de salvar.

## Balanceamento (sem abrir o Studio)

Os simuladores leem os números direto de `src/shared/Config/*.lua`:

```powershell
node tools/sim-grau.js
```
Tempos do grau e taxa de queda de jogadores-robô (reflexo lento/médio/rápido).
Teste valores sem editar o Lua: `node tools/sim-grau.js '{"Lift":3}'`

```powershell
node tools/sim-economia.js --detalhe
```
Tempo até liberar cada moto e ganho por segundo na rua.

Se mudar a fórmula do grau em `WheelieController.lua`, mude igual em `tools/sim-grau.js`.

## Trocando a arte (Dev 2)

| O quê | Onde colocar | Regra |
|---|---|---|
| Mapa | `workspace.Map` + `workspace.Plots` | Se `Plots` existir, o placeholder não é criado. Cada terreno: `Model` com `PrimaryPart` **Base** (80×80) com a frente (`LookVector`) virada para a avenida |
| Itens da oficina | `ServerStorage.TycoonItems.<Id>` | `Model` com `PrimaryPart`; é posicionado no `Offset` do item em `TycoonItems.lua` |
| Motos | `ServerStorage.BikeModels.<BikeId>` (sem modelo, usa o visual de `BikeArt.lua`) | `Model` com `PrimaryPart` no **eixo traseiro**, frente para −Z. Opcional: `VehicleSeat` chamado `DriverSeat` |
| HUD | `client/Controllers/HUD.lua` | Tudo criado por código; dá para trocar por uma ScreenGui pronta |

## O que falta para o MVP (checklist do GDD)

- [x] Mapa base com 1 avenida + 6 terrenos (placeholder)
- [x] Tycoon com 20 botões de compra
- [x] 5 motos desbloqueáveis + 1 VIP
- [x] Grau com barra de equilíbrio, multiplicador e ragdoll
- [x] DataStore
- [x] Game Passes (2x Dinheiro, Grau Fácil, Moto VIP, Escape) e pacotes de grana — **faltam os IDs reais**
- [x] Tradução PT/EN da interface
- [ ] Criar o Grupo no Roblox e publicar o jogo nele
- [ ] Criar os passes/produtos no Creator Dashboard e colar os IDs em `Monetization.lua`
- [ ] Testar no celular de verdade (Device Emulator do Studio + aparelho real)
- [ ] Balancear preços e ganhos (`Economy.lua`, `TycoonItems.lua`) com playtest
- [ ] Arte final do mapa, oficinas e motos (Dev 2)
- [ ] Título/descrição do jogo em inglês na página
