# Tycoon do Grau: notas para o Claude

Jogo Roblox (Luau, layout Rojo): tycoon de oficina de motos + grau (wheelie) na avenida.
Dupla: Dev 1 (código, dono do repo) e Dev 2 (arte). Responda em **português (PT-BR)**.

**Onde paramos:** `ETAPAS.md` (etapas 1-6, com o que falta). Leia antes de começar.
Etapa 4 (monetização) depende do usuário: `GUIA-MONETIZACAO.md`.

## Comandos (na pasta do projeto, só Node.js)
- `node tools/build-place.js [saida.rbxlx]`: gera `TycoonDoGrau.rbxlx` a partir de `src/`
  (substitui o Rojo; mesmas regras). Os `.rbxlx` estão no `.gitignore`: sempre recrie.
- `node tools/sim-grau.js ['{"Lift":2.6}']`: simula o grau com robôs (reação 0.25/0.15/0.08s).
- `node tools/sim-economia.js [--detalhe] ['{"Item":[preco,renda]}']`: tempo de progressão.
  Metas: 1ª moto nova ~10 min; Tigre 800 ~2 h (jogador médio).
- `node tools/set-ids.js Chave=ID|link`: cola IDs de passes/produtos em `Monetization.lua`
  (sem argumentos lista o que falta).

## Arquitetura
- `src/shared` (ReplicatedStorage.Shared): `Config/` (Bikes, TycoonItems, Economy,
  Monetization), `Locale` (PT/EN), `Format`, `Remotes` (servidor cria, cliente espera).
- `src/server`: `init.server.lua` chama Init na ordem Data → Monetization → Tycoon → Bike → Wheelie.
  MapBuilder cria mapa provisório (colorido, + iluminação) só se não houver `workspace.Map`/`Plots`.
  BikeArt monta o visual de cada moto pelo campo `Style` de `Bikes.lua`; rodas giram pelo
  Weld `SpinWeld` (BikeController). `ServerStorage.BikeModels.<Id>` substitui o visual.
- `src/client`: Controllers (BikeController, WheelieController, HUD, ButtonLabels, RagdollClient)
  + `ClientState`.
- Moto arcade: chassis invisível com LinearVelocity (Plane) + AlignOrientation; o grau é
  só visual (PivotWeld.C0), replicado pelo atributo `Pitch`. Dono da física = piloto.
- Dinheiro do grau é **autoritativo no servidor**: cliente manda zona 0/1/2 (~5x/s),
  servidor mede tempo, valida piloto/velocidade, paga ao pousar, perde ao cair.
- DataStore: UpdateAsync + session lock + recibos idempotentes. No Studio sem API Services
  o jogo roda sem salvar (aviso no Output, não é erro).
- Passes viram atributos `Pass_<Chave>` no Player; boost = atributo `ServerBoostUntil` no workspace.
  Id = 0 → loja mostra "Em breve".

## Armadilhas já resolvidas (não repita)
- **Não edite arquivos UTF-8 com PowerShell** (Get-Content/Set-Content estragam acentos e
  põem BOM). Use as ferramentas de edição de arquivo.
- Heredoc no bash come barras invertidas: escreva .js com a ferramenta de escrita.
- `GiveAllPassesInStudio` em `Monetization.lua` deve ficar **false**. Para testar efeitos,
  gere um arquivo à parte (`TycoonDoGrau-teste-passes.rbxlx`) e **nunca publique** esse.
- Depois que o Dev 2 tiver arte no Team Create, **não publique** o `.rbxlx` do build-place
  por cima (apaga a arte). Código entra via Rojo.
- Grau no teclado: ler `IsKeyDown` a cada frame (contar eventos de tecla falhava).
- Ver as motos no Studio: no Play, aba Servidor, barra de comandos com
  `require(game.ServerScriptService.Server.Services.BikeService).Build(player, id, cframe)`
  e `workspace.CurrentCamera.CFrame = ...` (Enter só quebra linha: clique em Correr).
- Material `Fabric` em peças pequenas parece "peludo": use SmoothPlastic.
- Câmera: `CameraSubject = humanoid` (seguir o banco que empina jogava a câmera pro céu).

## Testar no Studio com computer use (Windows)
- Abrir: `Start-Process "<caminho>\TycoonDoGrau.rbxlx"` pelo PowerShell.
  **Não use open_application**: abre um segundo Studio.
- Antes de teclar, clique no viewport (o foco às vezes fica no app do Claude).
- Janela → Saída abre o Output. F5 = Play, Shift+F5 = parar.
  Teste → Device Simulator para celular (iPhone XR foi validado).
- Pilotar: `hold_key w` e depois `hold_key w+shift` para o grau. Segurar direto cai em ~2 s
  (sem o pass Grau Fácil). Cuidado com as lombadas na avenida.

## Git
Repo público: github.com/mauriciocruzbarretojrpt-jpg/tycoon-do-grau (branch `main`).
`gh` instalado em `C:\Program Files\GitHub CLI\gh.exe` (pode não estar no PATH).
Autor dos commits configurado no repo com o e-mail noreply do GitHub.
