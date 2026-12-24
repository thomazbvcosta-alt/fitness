# Meu progresso

App Flutter multiplataforma para acompanhar água, peso e treinos, configurar
metas diárias/semanais/mensais e copiar o histórico como CSV. O card **Metas
diárias** reúne as metas de hoje — água (ml), treinos (sessões) e minutos de
treino — com barras de progresso e um atalho para editar as três de uma vez
(ex.: 500 ml de água e 3 treinos por dia). No canto inferior direito há um
quadrado clicável **Atividades ao ar livre** que abre uma tela com quantos km
você consegue correr (editável), quantos kg você já perdeu, a meta diária de
distância (em km, editável) e o registro de caminhadas, corridas e pedaladas de
bicicleta. Ao tocar em **Caminhada**, **Corrida** ou **Bicicleta**, o app usa o
GPS do aparelho (ou a localização do navegador) para calcular sozinho a
distância percorrida, com opções de pausar e retomar; ao finalizar, mostra um
mapa **OpenStreetMap** com o percurso exato, marcando o início e o fim, e salva
a rota para consulta posterior na lista de atividades. O GPS precisa de permissão de localização e funciona melhor em
locais abertos; no site é necessário acessar por HTTPS (o GitHub Pages já
oferece HTTPS). Na mesma tela há um card de **Planos** com o **Plano 3
(Atividades em Casa)** por R$ 0,50 a cada 6 meses. Ao clicar em pagar, aparece
a pergunta **Você realmente quer pagar?** com as opções **Sim** e **Não**; ao
escolher **Sim**, o app oferece **Pix**, **Cartão de Débito** e **Cartão de
Crédito**. No Pix ele mostra a chave, o Pix copia e cola e o botão de copiar,
com o pagamento indo direto para a conta do recebedor. Nos cartões ele abre o
link de pagamento configurado (ex.: link do Mercado Pago da conta do
recebedor). Depois de pagar, é preciso informar o e-mail e a chave de ativação
da pessoa específica (a chave provisória de teste é `CASA-050`, definida em
`lib/home_plan.dart` e configurável com `--dart-define=PLAN_ACTIVATION_KEY=...`).
Os dados de recebimento ficam em `lib/payment_config.dart` e podem ser
alterados no arquivo ou no build com `--dart-define=PAYMENT_PIX_KEY=...`,
`--dart-define=PAYMENT_CARD_CHECKOUT_URL=...`, `--dart-define=PAYMENT_PIX_CHECKOUT_URL=...`,
`--dart-define=PAYMENT_RECEIVER_NAME=...` e `--dart-define=PAYMENT_RECEIVER_CITY=...`.
Sem link de cartão configurado, a tela de cartão avisa que o recebedor ainda não
configurou o link e permite seguir com a chave de ativação. Depois de ativado, aparece na tela principal um novo quadrado com ponto de exclamação
vermelho e o aviso **Clique aqui para fazer atividades em casa**. A tela
**Atividades em casa** tem abdominais com tempo de treino editável, corrida e
caminhada pelo GPS e uma aba **Nutrição** para escolher as frutas usadas para
começar o treino ou a dieta. As escolhas ficam salvas no progresso. O modo
Bicicleta é gratuito e usa o GPS normalmente. O app exige uma
conta: para criar uma, informe e-mail, senha (mínimo de 6 caracteres) e gênero
(Masculino, Feminino ou Outro). Na web, ao entrar, o e-mail e o perfil
(gênero, idade e altura) ficam salvos no `localStorage` e, ao abrir a página
novamente, o app restaura o login e vai direto para a tela principal; o botão
de sair limpa esses dados salvos. Com o Supabase configurado, a conta sincroniza
o progresso entre dispositivos. Sem essa configuração, as contas ficam salvas
somente neste aparelho e cada uma tem seu próprio progresso local. O gênero
também aparece no perfil e pode ser alterado por lá. Também inclui um
cronômetro regressivo de treino; ao zerar, mostra a duração, a meta e o consumo
de água, peso, idade e altura, além de tocar um alerta e solicitar vibração.
Em Android, iOS e macOS, o cronômetro agenda uma notificação do sistema para
avisar mesmo se o app for fechado; ao reabrir, o tempo restante é restaurado.
No Android, aceite as permissões de notificação e de alarme exato. Sem a
permissão de alarme exato, o sistema pode atrasar o aviso. No navegador, o
cronômetro não consegue avisar depois que a página ou o navegador é fechado.

A estimativa de água usa 35 ml por kg e é apenas uma referência geral, não uma
recomendação médica individual.

## Site online e download

O app é publicado automaticamente no GitHub Pages a cada push na branch
`master`:

**https://thomazbvcosta-alt.github.io/fitness/**

No próprio site, o card **Baixar o app** permite:

- **Instalar app**: instala como aplicativo (PWA) no celular ou computador e
  abre direto da tela inicial; depois de instalado, o app funciona mesmo sem
  internet (os dados continuam salvos no aparelho).
- **Baixar para Android (APK)**: baixa o aplicativo Android em
  `https://thomazbvcosta-alt.github.io/fitness/download/fitness.apk`.
- **Baixar para Windows (ZIP)**: `download/fitness-windows.zip`.
- **Baixar para Linux (TAR.GZ)**: `download/fitness-linux.tar.gz`.
- **Baixar para macOS (ZIP)**: `download/fitness-macos.zip`.

O site inclui conteúdo estático em português, meta tags e dados estruturados
(JSON-LD) para aparecer em mecanismos de busca quando alguém pesquisar por
fitness, treinos, exercícios em casa, corrida, caminhada, bicicleta, dieta ou
nutrição.

O deploy é feito pelo workflow [`.github/workflows/deploy-web.yml`](./.github/workflows/deploy-web.yml),
que gera o site web (`flutter build web --release --base-href /fitness/`) e
também compila Android, Windows, Linux e macOS a cada push na `master`,
publicando todos os downloads em `dist/download` antes de enviar para o GitHub
Pages. O APK também fica versionado em `web/download/fitness.apk`; para
atualizá-lo localmente, rode `flutter build apk --release` e copie
`build/app/outputs/flutter-apk/app-release.apk` para esse caminho. O APK de
release está assinado com a chave de debug do Flutter, adequado para uso
pessoal e instalação direta (não para publicação na Play Store).

## Executar

### Modo local

```powershell
flutter run -d chrome
```

Ao abrir, crie uma conta com e-mail, senha e gênero ou entre com uma conta já
criada neste aparelho. As contas locais e o progresso de cada uma ficam apenas
neste dispositivo; a senha é guardada como hash com sal, não em texto puro.
Para usar a mesma conta em outros aparelhos, configure o Supabase abaixo.

### Sincronização online

1. Crie um projeto no [Supabase](https://supabase.com/).
2. No SQL Editor do projeto, execute [`supabase/schema.sql`](./supabase/schema.sql).
   A tabela usa Row Level Security para que cada conta só acesse os próprios dados.
3. Copie [`supabase-config.example.json`](./supabase-config.example.json) para
   `supabase-config.json` e preencha a URL do projeto e a chave **publishable**
   (ou anon pública) encontradas nas configurações da API do Supabase. Nunca
   coloque a chave `service_role` no app.
4. Inicie o app:

```powershell
flutter run -d chrome --dart-define-from-file=supabase-config.json
```

Crie uma conta no app informando e-mail, senha e gênero e use o mesmo e-mail e
senha nos outros aparelhos. O gênero fica salvo nos metadados da conta no
Supabase. O Supabase mantém os dados sincronizados. Se este aparelho já tiver
progresso local, o app perguntará antes de importá-lo para a conta.

O Supabase Flutter também oferece suporte a Android, iOS, macOS, Windows, Linux
e Web. Para executar em outro dispositivo, use o identificador correspondente
no `flutter run -d <dispositivo>` e a mesma configuração do Supabase.

No Windows, habilite o Modo de Desenvolvedor para permitir links de plugins.
