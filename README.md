# Meu progresso

App Flutter multiplataforma para acompanhar água, peso e treinos, configurar
metas diárias/semanais/mensais e copiar o histórico como CSV. Com o Supabase
configurado, uma conta sincroniza o progresso entre dispositivos. Sem essa
configuração, o app continua funcionando com dados locais. Também inclui um
cronômetro regressivo de treino; ao zerar, mostra a duração, a meta e o consumo
de água, peso, idade e altura, além de tocar um alerta e solicitar vibração.
Em Android, iOS e macOS, o cronômetro agenda uma notificação do sistema para
avisar mesmo se o app for fechado; ao reabrir, o tempo restante é restaurado.
No Android, aceite as permissões de notificação e de alarme exato. Sem a
permissão de alarme exato, o sistema pode atrasar o aviso. No navegador, o
cronômetro não consegue avisar depois que a página ou o navegador é fechado.

A estimativa de água usa 35 ml por kg e é apenas uma referência geral, não uma
recomendação médica individual.

## Executar

### Modo local

```powershell
flutter run -d chrome
```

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

Crie uma conta no app e use o mesmo e-mail e senha nos outros aparelhos. O
Supabase mantém os dados sincronizados. Se este aparelho já tiver progresso
local, o app perguntará antes de importá-lo para a conta.

O Supabase Flutter também oferece suporte a Android, iOS, macOS, Windows, Linux
e Web. Para executar em outro dispositivo, use o identificador correspondente
no `flutter run -d <dispositivo>` e a mesma configuração do Supabase.

No Windows, habilite o Modo de Desenvolvedor para permitir links de plugins.
