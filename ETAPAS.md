# Tycoon do Grau: etapas até o lançamento

O código dos sistemas do MVP já existe (`src/`). Daqui até o jogo publicado:

## Etapa 1: Arquivo do jogo pronto para abrir no Studio ✅
- [x] Script `tools/build-place.js` que monta `TycoonDoGrau.rbxlx` a partir de `src/`
      (mesmas regras do Rojo, sem precisar instalar nada; só Node.js)
- [x] Gerar o arquivo e conferir que contém todos os scripts nos lugares certos

**Pronto quando:** dá dois cliques em `TycoonDoGrau.rbxlx` e o jogo abre no Studio.

## Etapa 2: Primeiro playtest no Studio (quase toda feita)
- [x] Play no Studio (PC): Output sem erros depois das correções
- [x] Comprar item da oficina, pegar moto, pilotar, grau pago, queda com ragdoll e aviso
- [x] Device Simulator (iPhone XR): HUD cabe, GRAU não cobre o botão de sair, analógico pilota
- [ ] Salvar e voltar: precisa ligar "Enable Studio Access to API Services" (ou testar publicado)
- [ ] Segurar o botão GRAU no celular junto com o analógico (o teste automático não aperta os dois juntos)
- [ ] Test → Clients and Servers com 2 jogadores: ver o grau do outro, terrenos separados

Corrigido nesta etapa:
- Erro `BikeService:268` ao trocar de moto (moto antiga sendo apagada)
- Grau pelo teclado não derrubava ao segurar: a contagem de teclas se perdia;
  agora lê o estado real da tecla a cada frame
- Câmera ia para o céu no grau (seguia o banco que empina); agora segue o personagem
- Chat cobria o botão Garagem; barra do grau ficava por baixo do botão GRAU
- Texto de ajuda no celular não fala mais em "Shift"

**Pronto quando:** o ciclo completo roda sem erro vermelho no Output.

## Etapa 3: Sensação e balanceamento ✅ (primeira passada, por simulação)
- [x] Simulador do grau: `node tools/sim-grau.js`
- [x] Simulador da progressão: `node tools/sim-economia.js --detalhe`
- [x] Grau ajustado (`Economy.lua`): verde seguro para todos; vermelho paga ~2x e
      só reflexo rápido segura (lento cai 100%, médio ~60%, rápido ~1%)
- [x] Preços e renda ajustados (`TycoonItems.lua`): jogador médio libera
      GC 160 em ~11 min, Fazerinha em ~35, X-Trail em ~1h07, Tigre em ~1h50
- [x] Renda passiva virou complemento (antes era 25x o grau e a habilidade não importava)
- [x] Pacotes de grana proporcionais (o Mega dava $500K e pulava o jogo)
- [x] Mapa: praças de retorno nas pontas e muretas (antes dava para cair do mapa)
- [ ] **Playtest com gente de verdade**: os robôs não sentem tédio nem diversão.
      Cronometre 3-5 pessoas e compare com a tabela do `sim-economia.js`

Metas usadas (mude em `tools/` se a dupla decidir outras): 1ª moto nova em ~10 min,
Tigre 800 em ~2 h para o jogador médio.

## Etapa 4: Grupo e monetização (código pronto; falta a parte na sua conta)
Passo a passo completo em **`GUIA-MONETIZACAO.md`**.

Feito:
- [x] Preços sugeridos, nomes e descrições PT/EN em `Monetization.lua`
- [x] Item sem ID aparece "Em breve" na loja; Output avisa quais faltam
- [x] `node tools/set-ids.js Nome=ID` cola os IDs sem editar código
- [x] Efeitos testados no Studio com `TycoonDoGrau-teste-passes.rbxlx`:
      loja "Já é seu", Hornetão VIP liberado, 2x no grau (x13,8 no Hornetão),
      Grau Fácil segurando, Output sem erros
- [ ] Fogo no escape: código confere, mas não vi a chama na tela (o teste caiu na lombada)

Falta (na sua conta):
- [ ] Criar o Grupo no Roblox e definir a % de reinvestimento (GDD: 20-30%)
- [ ] Publicar o jogo no Grupo; ativar API Services
- [ ] Criar os 4 Game Passes e os 5 Developer Products; colar os IDs
- [ ] Testar cada compra (no Studio as compras são de teste e não cobram)

## Etapa 5: Arte
Primeira passada feita por código (vale até o Dev 2 trocar por modelos próprios):
- [x] Motos procedurais em `BikeArt.lua`: um estilo por moto (scooter, rua, esportiva,
      trilha, naked, superesportiva VIP), rodas com aro e raios que **giram** com a
      velocidade, tanque arredondado, faróis neon com luz, placa "GRA…", cores em `Bikes.lua`
- [x] Mapa provisório colorido (`MapBuilder.lua`): prédios com lojas e toldos, palmeiras,
      postes, bandeirinhas, faixas de pedestre, zebrado, lombadas amarelo/preto,
      arcos "OFICINA N", outdoor nas praças, morros no horizonte
- [x] Iluminação de fim de tarde (saturação, bloom no neon, nuvens), só com o mapa provisório
- [ ] Itens da oficina ainda são blocos (`TycoonItems.lua` / `ServerStorage.TycoonItems`)
- [ ] Desempenho no celular real: o mapa tem ~3 mil peças ancoradas; conferir FPS
- [ ] (Dev 2) Modelos finais em `ServerStorage.BikeModels` e mapa em `workspace.Map`/`Plots`
- [ ] HUD final (cores, ícones, fonte)

## Etapa 6: Lançamento
- [ ] Teste em celular real (Android e iPhone) e console, se possível
- [ ] Título, descrição e ícone em PT e EN; thumbnails
- [ ] Primeiros vídeos curtos (TikTok/Shorts) com quedas em ragdoll
- [ ] Publicar e acompanhar retenção nos primeiros dias
