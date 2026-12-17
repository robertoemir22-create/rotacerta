# RotaCerta — copiloto gratuito para motorista de aplicativo

Semáforo de corridas (verde/amarelo/vermelho), lucro líquido por corrida, voz, histórico,
print automático, controle de custos e metas diárias/mensais com redistribuição.
Sem anúncios, sem conta, sem internet: os dados ficam só no seu celular.

## O que funciona em cada celular

| Função | Android | iPhone |
|---|---|---|
| Cartão colorido por cima da Uber/99 (leitura automática da oferta) | Sim | Não* |
| Voz, som por cor, print automático, histórico, atalho de mapa | Sim | Não* |
| Calculadora manual de corrida com semáforo | Sim | Sim |
| Custos, gasto fixo por km, despesas do dia, parcela do carro | Sim | Sim |
| Meta do mês e do dia, diluir/ajustar proporcional nos dias restantes | Sim | Sim |

*O iOS não permite que um app leia a tela de outro app nem desenhe por cima dele.
Isso é regra da Apple, não dá para contornar (o GigU também só faz isso no Android).

## Como gerar o app (sem precisar instalar nada no seu computador)

1. Crie uma conta grátis no github.com e um repositório novo (privado).
2. Envie todos os arquivos desta pasta para o repositório (botão "Add file > Upload files").
3. Abra a aba **Actions**, escolha **Gerar app** e clique em **Run workflow**.
4. Em uns 10 minutos, abra a execução concluída e baixe **RotaCerta-android** (contém o `app-release.apk`).
5. Mande o APK para o celular, toque nele e permita "instalar de fontes desconhecidas".

### Ativar a leitura de ofertas (Android)
1. Abra o RotaCerta > aba **Corridas** > **Ativar agora** > escolha **RotaCerta** > ligar.
   (Se aparecer "configuração restrita": Informações do app > menu ⋮ > *Permitir configurações restritas*.)
2. Em **Ajustes > Abrir ajustes de bateria**, deixe o RotaCerta **sem restrição**.
3. Toque em **Testar cartão** para ver como fica.

### iPhone
O build de iOS do workflow sai sem assinatura. Para instalar no iPhone é preciso um Mac com Xcode
(conta Apple gratuita instala por 7 dias; a paga de US$ 99/ano permite TestFlight/App Store).
No iPhone o app funciona como controle financeiro + calculadora.

## Importante (leia)
- O código **não foi compilado nem testado em celular real** no ambiente onde foi escrito.
  O primeiro build no GitHub pode apontar algum erro de compilação; se acontecer, me mande o log.
- A leitura das ofertas depende de como a Uber/99 desenham a tela. Se o cartão não aparecer numa
  corrida real: Ajustes > **Ver texto da última tela lida** > Copiar, e me envie. Eu ajusto o leitor.
- Os nomes técnicos dos apps (`com.ubercab.driver`, `com.app99.driver`) estão em
  `android_overlay/res/xml/accessibility_config.xml` e em `OfferService.kt`.
- Uber e 99 podem proibir ferramentas de terceiros nos termos de uso. Use por sua conta.
- Prints são salvos em Imagens/RotaCerta (Android 11 ou mais novo).
- As mensagens prontas são copiadas para a área de transferência (botão "Msg" do cartão);
  o app não digita sozinho dentro da Uber/99.

## Estrutura
- `lib/` telas e regras (Flutter/Dart): `logic.dart` (custos, semáforo, metas), `store.dart` (dados)
- `android_overlay/` módulo nativo Android: leitor de tela, cartão flutuante, voz, print
- `setup.sh` gera as pastas android/ e ios/ e aplica o módulo nativo
- `.github/workflows/build.yml` gera o APK automaticamente
