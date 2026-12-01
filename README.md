# Agile Knowledge

Aplicação Flutter para registrar ocorrências, investigar causas, acompanhar
ações e reutilizar os aprendizados de melhoria contínua. A autenticação e os
dados usam Supabase, com políticas RLS para isolar os registros de cada conta.

## Telas incluídas

- Dashboard;
- lista de ocorrências;
- registro de novo atraso;
- investigação guiada com 5 Porquês;
- catálogo e aplicação guiada de Ishikawa, PDCA e Matriz de Priorização;
- acompanhamento do plano de ação;
- histórico de aprendizados.

O dashboard apresenta, para o usuário autenticado, o total de ocorrências,
ações pendentes, ações concluídas e resultados registrados. Os indicadores usam
contagens exatas no Supabase, não exibem dados demonstrativos e respeitam as
mesmas políticas RLS dos fluxos detalhados.

## Organização

```text
lib/
├── app/                    # Aplicação e rotas
├── core/
│   ├── constants/          # Espaçamentos e constantes visuais
│   └── theme/              # Cores e tema Material
├── features/
│   ├── dashboard/
│   ├── occurrences/
│   ├── investigations/
│   ├── actions/
│   └── history/
└── shared/widgets/         # Componentes usados por várias telas
```

## Como executar

O ambiente onde o esqueleto foi criado não contém o Flutter SDK, então as
pastas de plataforma não foram geradas. Em um computador com Flutter instalado:

```bash
flutter create .
flutter pub get
Copy-Item config/dev.example.json config/dev.json
flutter run --dart-define-from-file=config/dev.json
```

O comando `flutter create .` adiciona Android, iOS, Web, Windows, macOS e Linux
sem substituir a pasta `lib`.

## Configurar autenticação e banco

1. Crie um projeto gratuito no Supabase.
2. Copie `config/dev.example.json` para `config/dev.json` e preencha a URL e a
   chave publicável do projeto. O arquivo real fica ignorado pelo Git.
3. Execute, em ordem, os arquivos em `supabase/migrations/` no SQL Editor do
   Supabase ou aplique as migrações pela CLI.
4. Inicie o app com `--dart-define-from-file=config/dev.json`.

O catálogo de métodos é criado pela migração
`202612010001_create_analysis_method_catalog.sql`. Para administrar
arquivamentos, atribua `{"role":"admin"}` ao `app_metadata` da conta pelo
ambiente seguro do Supabase. O aplicativo nunca concede esse papel por dados
editáveis do perfil.

Para publicar a versão Web, use a mesma estratégia com um arquivo de produção
fora do Git:

```bash
flutter build web --dart-define-from-file=config/prod.json
```

## Qualidade e testes

Com Flutter disponível no `PATH`, execute:

```bash
dart format --output=none --set-exit-if-changed lib test
flutter analyze --no-fatal-infos
flutter test
```

A suíte cobre autenticação e cadastro, registro de ocorrência, investigação com
5 Porquês, plano e acompanhamento da ação, avaliação do resultado, aprendizado,
histórico, dashboard responsivo e as validações de Ishikawa, PDCA, Matriz de
Priorização, catálogo ativo e preservação de aplicações históricas.

O workflow `.github/workflows/flutter.yml` repete formatação, análise, testes e
build Web em pushes e pull requests.

## Publicação na Vercel

O arquivo `vercel.json` usa `scripts/vercel_build.sh` para preparar o Flutter
Web e publicar `build/web`. No projeto da Vercel, configure somente estas
variáveis de ambiente:

- `SUPABASE_URL`;
- `SUPABASE_PUBLISHABLE_KEY`;
- `EMAIL_CONFIRMATION_REDIRECT_URL` (opcional).

Os valores reais devem permanecer nas configurações da Vercel e nunca ser
versionados. Depois do deploy, configure o domínio público em **Authentication
> URL Configuration** no Supabase e inclua-o nas Redirect URLs permitidas.

Para demonstrar a entrega, crie uma conta de teste, registre uma ocorrência,
abra **Escolher método de análise**, conclua uma análise guiada e confirme que
o resumo final fica associado somente à conta autenticada. Depois conclua os 5
Porquês, planeje e avalie a ação e confirme que o dashboard e o histórico
refletem apenas os registros dessa conta.

### Confirmação de e-mail

No painel do Supabase, em **Authentication > URL Configuration**:

1. mantenha **Confirm email** habilitado;
2. configure o endereço público da aplicação como **Site URL**;
3. inclua `https://SEU-DOMINIO/` em **Redirect URLs**.

Durante o cadastro web, o aplicativo envia automaticamente essa rota do
domínio aberto para o Supabase. Para fixar uma URL de produção ou suportar um
aplicativo nativo, informe também `EMAIL_CONFIRMATION_REDIRECT_URL` no arquivo
de configuração fora do Git. A URL deve coincidir exatamente com uma Redirect
URL permitida no Supabase.

Após confirmar, o usuário retorna autenticado ao site e vê uma notificação de
sucesso. O aplicativo só considera autenticada uma sessão cujo
`emailConfirmedAt` tenha sido informado pelo Supabase; as rotas privadas ficam
indisponíveis para contas pendentes.

O aplicativo nunca recebe nem armazena hashes de senha. O Supabase Auth faz o
processamento no servidor; o banco público mantém somente o perfil do usuário.
As políticas RLS garantem que cada usuário leia e altere apenas o próprio perfil.

## Fluxo entregue

- cadastro com nome, e-mail e senha validada;
- registro, consulta e detalhe de ocorrências vinculadas à conta autenticada;
- análise guiada e retomável dos 5 Porquês, com revisão antes da finalização;
- recomendação baseada somente em métodos ativos cadastrados;
- aplicação guiada e retomável de Ishikawa, PDCA e Matriz de Priorização;
- arquivamento administrativo sem excluir aplicações históricas;
- registro da causa provável e de um plano de ação vinculado à investigação;
- avaliação da ação com resultado, classificação e aprendizado obrigatório;
- histórico filtrável por status e resultado, com detalhe do ciclo completo;
- login, persistência de sessão e logout;
- redirecionamento de rotas privadas para a tela de entrada;
- página inicial personalizada com o nome autenticado;
- dashboard responsivo calculado a partir dos registros do usuário autenticado;
- credenciais de ambiente fora do código-fonte;
- mensagens de erro sem registrar senha ou outros dados sensíveis.

Os critérios e o roteiro de validação desta entrega estão em
`docs/dashboard_release_acceptance.md`.

Os cenários dos novos métodos estão em
`docs/analysis_methods_acceptance.md`.
