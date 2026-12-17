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

## Assistente de investigação com Gemini (opcional)

O assistente fica desativado por padrão. O fluxo manual não depende dele.
Cada solicitação parte de um botão e usa a sessão do usuário. A função
`ai-assistant` lê os dados salvos pelas políticas RLS e envia ao Gemini
3.1 Flash-Lite o título, o contexto, o impacto e os seguintes dados da etapa.

- Na escolha do método, envia a situação selecionada e o catálogo ativo de
  métodos executáveis. O Gemini indica uma opção, o motivo e o primeiro passo.
  O usuário decide se quer abrir o método ou seguir a recomendação manual.
- No Ishikawa e no PDCA, usa o último rascunho salvo. Salve antes de solicitar
  sugestões para incluir edições recentes. Cada hipótese do Ishikawa pode ser
  adicionada à categoria sem substituir causas existentes. A prioridade
  continua com a equipe. No PDCA, revise cada proposta e informe a execução e
  os resultados reais antes de concluir.
- Nos 5 Porquês, envia apenas as respostas anteriores. A pergunta original
  continua visível e a resposta fica a cargo da equipe.
- No plano, envia as cinco respostas ou o resumo da análise escolhida.
  O usuário aplica cada campo separadamente e confirma substituições.
- Na revisão, inclui a causa, a ação, o resultado esperado e o indicador
  do rascunho salvo. Concluir a investigação continua sendo uma ação manual.

Os campos livres podem conter informações sensíveis. Revise a política de
dados da equipe antes de habilitar o envio. A função não registra os textos
nem envia os IDs, o campo de responsável ou o prazo ao modelo.

Para atualizar uma instalação da fase 1, publique a nova versão de
`ai-assistant` com `index.ts` e `handler.mjs` antes de atualizar o app.
A fase 2 usa a mesma chave, a mesma cota e as mesmas tabelas.

### Ativação em ambiente de teste

1. Aplique as migrações do projeto até `202612170001_limit_ai_requests.sql`.
2. Cadastre `GEMINI_API_KEY` em **Edge Functions → Secrets** no Supabase.
   A chave é exclusiva do servidor. Mantenha-a fora do Flutter e da Vercel.
3. No projeto Supabase vinculado, execute `supabase functions deploy ai-assistant`
   mantendo a verificação de JWT habilitada.
4. Defina `"AI_ENABLED": true` em `config/dev.json` e reinicie o Flutter com
   `--dart-define-from-file=config/dev.json`. Para o build da Vercel, configure
   `AI_ENABLED=true` e gere um novo build.

O limite é de 20 tentativas por conta por dia, com renovação à meia-noite
em São Paulo. Falhas após a reserva também contam. Para validar, use
`node --test supabase/tests/ai_assistant.test.mjs`, `flutter test` e, no
Supabase local migrado, `psql -v ON_ERROR_STOP=1 -f supabase/tests/ai_usage.sql`.
Teste com uma ocorrência fictícia e confira o rascunho antes e depois de
dispensar uma sugestão.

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
