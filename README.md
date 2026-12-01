# Agile Knowledge — esqueleto Flutter

Base inicial do Agile Knowledge com telas, tema, navegação, componentes
reutilizáveis, autenticação com Supabase, rotas privadas e a estrutura inicial
do banco de dados.

## Telas incluídas

- Dashboard;
- lista de ocorrências;
- registro de novo atraso;
- investigação guiada com 5 Porquês;
- acompanhamento do plano de ação;
- histórico de aprendizados.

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

Para publicar a versão Web, use a mesma estratégia com um arquivo de produção
fora do Git:

```bash
flutter build web --dart-define-from-file=config/prod.json
```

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
- registro da causa provável e de um plano de ação vinculado à investigação;
- avaliação da ação com resultado, classificação e aprendizado obrigatório;
- histórico filtrável por status e resultado, com detalhe do ciclo completo;
- login, persistência de sessão e logout;
- redirecionamento de rotas privadas para a tela de entrada;
- página inicial personalizada com o nome autenticado;
- credenciais de ambiente fora do código-fonte;
- mensagens de erro sem registrar senha ou outros dados sensíveis.

## Próximos passos sugeridos

1. Escolher uma solução de estado e injeção de dependência.
2. Ampliar a cobertura de integração das políticas RLS em um projeto Supabase
   local.
3. Automatizar a aplicação das migrações no fluxo de publicação.
