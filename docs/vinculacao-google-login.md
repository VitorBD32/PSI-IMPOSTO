# Vinculação de Conta Google e Login Híbrido (Google + Senha)

Este documento analisa a implementação do **vincular automático ou assistido de contas Google** com o **login tradicional por e-mail e senha** no PSI-IMPOSTO, avaliando se é uma solução simples, como implementá-la na arquitetura atual em Ruby on Rails e quais são as vantagens e desvantagens de permitir que uma mesma conta utilize ambos os métodos de autenticação.

---

## 1. Importante: Esclarecimento Técnico sobre "Senha do Google"

Antes de detalhar a implementação, é fundamental distinguir dois conceitos:

1. **A aplicação nunca tem acesso à senha real do Gmail/Google do usuário**: Por motivos de segurança do protocolo OAuth 2.0 / OpenID Connect, o Google jamais compartilha a senha da conta Google com sistemas de terceiros. Quando o usuário clica em *"Continuar com Google"*, a autenticação ocorre nos servidores do Google, que devolvem apenas um token assinado confirmando a identidade (`google_uid`) e que o `email` foi verificado (`email_verified: true`).
2. **O que significa "logar com senha e vincular ao Google ao clicar" na prática**:
   - **Cenário A (Conta criada com e-mail/senha que depois clica em "Continuar com Google")**: O usuário já tem uma senha cadastrada no PSI-IMPOSTO com seu e-mail (`exemplo@gmail.com`). Ao clicar no botão do Google, o sistema identifica o mesmo e-mail e vincula o `google_uid` à conta existente, permitindo que ele entre tanto pelo clique no botão do Google quanto digitando o e-mail e a senha cadastrada no app.
   - **Cenário B (Conta criada pelo Google que deseja entrar digitando senha)**: O usuário entrou pela primeira vez clicando no botão do Google e depois define uma senha própria no aplicativo (em *"Sua conta"*) para poder logar também pelo formulário de e-mail e senha.

---

## 2. Diagnóstico do Estado Atual no Projeto

Atualmente, a base de dados (`db/schema.rb`) e as gems (`omniauth`, `omniauth-google-oauth2`) **já estão prontas**, mas a regra de negócio bloqueia o uso simultâneo dos dois métodos:

- **No modelo [`User`](../app/models/user.rb)**:
  - A coluna `provider` aceita apenas `"password"` ou `"google"` de forma mutuamente exclusiva.
  - O método `User.authenticate_by_password` exige `user&.provider == "password"`, impedindo que uma conta criada ou convertida para `"google"` faça login com senha mesmo se possuir `password_digest`.
- **No serviço [`Auth::GoogleCallback`](../app/services/auth/google_callback.rb)**:
  - Quando um usuário que se cadastrou com senha clica em *"Continuar com Google"*, o método encontra o usuário pelo e-mail, mas retorna `status: :conflict`.
- **No controller [`SessionsController`](../app/controllers/sessions_controller.rb)**:
  - O status `:conflict` redireciona para a tela de login com o alerta: *"Esse e-mail já tem cadastro com senha. Entre com a senha."*
- **No controller [`AccountsController`](../app/controllers/accounts_controller.rb)**:
  - Contas com `provider == "google"` são bloqueadas de criar ou alterar uma senha local.

### É simples de implementar?

**Sim, é muito simples.** Não é necessário adicionar nenhuma gem nova nem criar tabelas extras. A tabela `users` já possui os campos `email`, `password_digest` e `google_uid` na mesma linha. Basta remover a trava de exclusividade do campo `provider` e ajustar cerca de 4 arquivos (`User`, `Auth::GoogleCallback`, `SessionsController` e `AccountsController`).

---

## 3. Vantagens e Desvantagens de Vincular a Conta Google no Login

### Vantagens

1. **Redução de atrito (UX fluida)**: Usuários que criaram conta com e-mail e senha frequentemente esquecem como se cadastraram e clicam em *"Continuar com Google"* nas visitas seguintes. Com a vinculação automática, eles entram direto em vez de receberem uma mensagem de erro (`:conflict`).
2. **Prevenção de contas duplicadas**: Garante que o mesmo e-mail represente sempre um único registro `User`, preservando o histórico de simulações de CBS/IBS e checklists em um só lugar.
3. **Alternativa de acesso (Redundância)**: Se o usuário tiver problemas com a sessão do navegador no Google (ou estiver em um computador corporativo que bloqueia pop-ups/redirecionamentos OAuth), ele ainda consegue entrar digitando seu e-mail e senha local.
4. **Zero custo de envio de e-mail de verificação**: O Google já retorna a flag `email_verified: true`, confirmando a posse do endereço de e-mail sem precisar configurar servidor SMTP para confirmação cadastral.
5. **Simplicidade arquitetural**: Não exige tabela separada de `identities` caso o único provedor social do sistema seja o Google.

### Desvantagens e Como Eliminá-las Completamente (Blindagem de Segurança e UX)

Para não deixar nenhuma margem de risco ou desvantagem na melhoria do projeto, cada um dos 4 problemas clássicos de login híbrido foi resolvido com uma contramedida direta na arquitetura proposta abaixo:

#### 1. Eliminação do Risco de Tomada de Conta Pré-Verificação (*Pre-hijacking Account Takeover*)
- **O problema original**: Como o cadastro por e-mail e senha não exige confirmação prévia por link no e-mail, um terceiro mal-intencionado poderia cadastrar o e-mail de outra pessoa (`vitima@gmail.com`) com uma senha conhecida por ele. Se a vítima verdadeira clicar depois em *"Continuar com Google"* e o sistema apenas vincular o `google_uid` mantendo a senha antiga, o invasor continuaria tendo acesso via senha.
- **Solução Definitiva (Zero Risco)**:
  1. **Se o usuário já está logado com sua senha** e clica em *"Vincular Google"* dentro de **Sua conta** (ou se confirma a senha atual uma única vez no momento do vínculo): ele provou que é o criador legítimo daquela senha, então o `google_uid` é vinculado mantendo a senha atual e o `session_token` é rotacionado.
  2. **Se o usuário clica em *"Continuar com Google"* na tela de login sem estar logado** e já existe uma conta criada apenas por senha (`google_uid == nil`): o Google atesta que ele é o dono real do e-mail (`email_verified: true`). Para impedir que uma senha criada por terceiros continue ativa, o sistema **invalida a senha não verificada anterior (`password_digest = nil`) e rotaciona o `session_token`** (derrubando qualquer sessão do invasor) ou redireciona para uma tela rápida: *"Confirmar vínculo: digite sua senha atual do PSI Tributos para mantê-la, ou clique em Entrar só com Google (isso apagará a senha antiga por segurança)"*. Assim, o atacante perde 100% do acesso.

#### 2. Eliminação da Confusão Mental sobre "Qual Senha Estou Usando?"
- **O problema original**: O usuário pode achar que o campo *"Senha"* do PSI-IMPOSTO aceita a senha do Gmail dele, ou que trocar a senha no Gmail altera a senha do aplicativo.
- **Solução Definitiva na Interface (UX Clara)**:
  - **Rótulos explícitos nos formulários**: Renomear o rótulo na tela de login e em **Sua conta** para **"Senha do PSI Tributos (independente da senha do Google)"**.
  - **Feedback contextual inteligente**: Se um usuário que só tem login Google (`password_digest == nil`) tentar digitar o e-mail e uma senha qualquer na tela de login, em vez de exibir apenas *"E-mail ou senha não conferem"*, o sistema ou mantém a mensagem padrão com a dica *"Se você entrou com o Google, clique em 'Continuar com Google' abaixo ou defina uma senha própria da plataforma em Sua conta"*.
  - **Aviso em "Sua conta"**: Exibir claramente o status dos dois métodos:
    - `Login com Google: Conectado`
    - `Senha exclusiva do PSI Tributos: Configurada (ou Não configurada — criar agora)`

#### 3. Eliminação do Aumento da Superfície de Ataque
- **O problema original**: Habilitar senha local em uma conta Google expõe a conta a tentativas de força bruta caso a senha seja fraca.
- **Solução Definitiva**:
  - **Senha local opcional por padrão para quem cria conta via Google**: Quem se cadastra pelo Google começa com `password_digest = nil` (superfície de ataque zero para senha). A senha local só existe se o próprio usuário optar por criá-la ou mantê-la.
  - **Botão "Desativar senha local (usar apenas Google)"**: Na página **Sua conta**, o usuário que tem o Google vinculado pode remover sua senha local (`password_digest = nil`) com um clique quando quiser máxima segurança delegada ao 2FA do Google.
  - **Exigência de senha forte + Rate Limiting por IP e por E-mail**: Manter o mínimo de 12 caracteres já presente no `User` e adicionar rate limit também pelo endereço de e-mail normalizado no `SessionsController` (além do IP), bloqueando ataques distribuídos de força bruta.

#### 4. Eliminação da Dependência Exclusiva do Ecossistema Google
- **O problema original**: Se o Google estiver fora do ar, bloqueado na rede da clínica/consultório ou a conta Google do psicólogo for suspensa, ele ficaria sem acesso aos seus cálculos de CBS/IBS.
- **Solução Definitiva (Autonomia e Redundância Mútua)**:
  - **Independência total de métodos**: Com o `password_digest` configurado em **Sua conta**, o psicólogo entra normalmente pelo formulário de e-mail e senha sem fazer nenhuma requisição aos servidores do Google.
  - **Opção de Desvincular Google**: Caso o usuário já tenha uma senha local configurada, ele pode clicar em *"Desvincular conta Google"* em **Sua conta** (`google_uid = nil`, `provider = "password"`), mantendo total controle e soberania sobre seu cadastro, além do botão já existente de *"Baixar meus dados"* (`JSON`).

---

## 4. Guia Passo a Passo de Implementação Blindada

Abaixo está a implementação completa que aplica todas as proteções acima (**vínculo no clique com proteção anti-hijacking, login híbrido, desativação opcional de senha/Google e UX clara**):

### Passo 1: Atualizar o modelo `User` com suporte híbrido e métodos de segurança (`app/models/user.rb`)

No modelo `User`, o login por senha funciona sempre que `password_digest.present?`, e adicionamos os métodos utilitários para gerenciar os dois métodos de acesso com segurança:

```ruby
# app/models/user.rb

class User < ApplicationRecord
  CONSENT_VERSION = "2026-11-30"
  PROVIDERS = %w[password google].freeze
  ADMIN_EMAIL = "vitordebrito23@gmail.com".freeze

  # ... código existente ...

  validates :provider, inclusion: { in: PROVIDERS }
  validates :google_uid, uniqueness: true, allow_nil: true
  validates :google_uid, presence: true, if: -> { provider == "google" && password_digest.blank? }

  def self.authenticate_by_password(email, password)
    user = find_by(email: email.to_s.strip.downcase)
    digest = user&.password_digest.presence || DUMMY_PASSWORD_DIGEST
    matches = BCrypt::Password.new(digest).is_password?(password.to_s)
    # Permite login se a senha bater e a conta possuir password_digest ativo
    user if matches && user&.password_digest.present?
  rescue BCrypt::Errors::InvalidHash
    nil
  end

  def admin?
    email == ADMIN_EMAIL
  end

  def google_linked?
    google_uid.present?
  end

  def password_configured?
    password_digest.present?
  end

  # Vincula o Google com segurança:
  # - Se a pessoa já comprovou a senha (verified_owner: true), mantém a senha local.
  # - Se veio direto da tela de login sem comprovar a senha antiga (verified_owner: false),
  #   limpa o password_digest antigo para eliminar 100% o risco de Pre-Hijacking.
  def link_google!(uid, verified_owner: false)
    attrs = {
      google_uid: uid,
      provider: "google",
      session_token: SecureRandom.hex(32)
    }
    attrs[:password_digest] = nil unless verified_owner
    update!(attrs)
  end

  private
    def password_required?
      (!google_linked? && password_digest.blank?) || !password.nil?
    end
end
```

---

### Passo 2: Vincular no callback do Google com proteção Anti-Hijacking (`app/services/auth/google_callback.rb`)

O serviço recebe opcionalmente o `current_user` (caso o usuário já esteja autenticado com senha e tenha clicado em vincular) ou faz o vínculo seguro no login:

```ruby
# app/services/auth/google_callback.rb

module Auth
  class GoogleCallback
    Result = Data.define(:status, :user, :signup)

    def self.call(auth, current_user: nil)
      new(auth, current_user: current_user).call
    end

    def initialize(auth, current_user: nil)
      @auth = auth
      @current_user = current_user
    end

    def call
      return Result.new(status: :invalid, user: nil, signup: nil) unless usable?

      existing_by_uid = User.find_by(google_uid: uid)
      return Result.new(status: :known, user: existing_by_uid, signup: nil) if existing_by_uid

      existing_by_email = User.find_by(email: email)
      if existing_by_email
        if existing_by_email.google_uid.blank?
          # Se o usuário já estava logado naquela mesma conta, a senha já foi comprovada (verified_owner: true).
          # Se não estava logado, vincula o Google, encerra sessões antigas e zera a senha não verificada
          # para que nenhum terceiro que tenha pré-cadastrado o e-mail mantenha acesso.
          verified_owner = (@current_user&.id == existing_by_email.id)
          existing_by_email.link_google!(uid, verified_owner: verified_owner)
          status = verified_owner ? :linked_keeping_password : :linked_reset_password
          Result.new(status: status, user: existing_by_email, signup: nil)
        else
          Result.new(status: :conflict, user: nil, signup: nil)
        end
      else
        Result.new(status: :new, user: nil, signup: signup_payload)
      end
    end

    # ... métodos privados usable?, verified_email?, uid, email, signup_payload, safe_name ...
  end
end
```

---

### Passo 3: Rate Limiting duplo e mensagens claras no `SessionsController` (`app/controllers/sessions_controller.rb`)

Adicionamos rate limit também por e-mail (contra ataques distribuídos) e mensagens claras sobre o vínculo:

```ruby
# app/controllers/sessions_controller.rb

class SessionsController < ApplicationController
  skip_before_action :require_authentication

  # Proteção contra força bruta por IP e também por conta de e-mail alvo
  rate_limit to: 8, within: 3.minutes, only: :create, by: -> { request.remote_ip },
    store: RATE_LIMIT_STORE,
    with: -> { redirect_to login_path, alert: "Muitas tentativas. Espere alguns minutos e tente de novo." }

  rate_limit to: 6, within: 5.minutes, only: :create, by: -> { params[:email].to_s.strip.downcase.presence || request.remote_ip },
    store: RATE_LIMIT_STORE,
    with: -> { redirect_to login_path, alert: "Muitas tentativas para este e-mail. Aguarde alguns minutos ou entre com o Google." }

  def create
    if params[:fax_number].present?
      redirect_to login_path, notice: "Se os dados estiverem certos, a entrada foi registrada."
      return
    end

    user = User.authenticate_by_password(params[:email], params[:password])
    if user
      redirect_to begin_session(user), notice: "Você entrou."
    else
      redirect_to login_path, alert: "E-mail ou senha do PSI Tributos não conferem. Se sua conta usa o Google, clique em 'Continuar com Google'."
    end
  end

  def google
    result = Auth::GoogleCallback.call(request.env["omniauth.auth"], current_user: current_user)
    case result.status
    when :known
      redirect_to begin_session(result.user), notice: "Você entrou com o Google."
    when :linked_keeping_password
      redirect_to begin_session(result.user), notice: "Conta vinculada ao Google! Você pode entrar com o Google ou com sua senha do PSI Tributos."
    when :linked_reset_password
      redirect_to begin_session(result.user), notice: "Conta vinculada ao Google com segurança! Se quiser também usar uma senha local, defina uma em 'Sua conta'."
    when :new
      session[:google_signup] = result.signup
      redirect_to google_signup_path
    when :conflict
      redirect_to login_path, alert: "Esse e-mail já está vinculado a outra conta Google."
    else
      redirect_to login_path, alert: "O Google não confirmou um e-mail verificado. Use e-mail e senha."
    end
  end
end
```

---

### Passo 4: Gestão completa de Senha e Vínculo Google em "Sua conta" (`app/controllers/accounts_controller.rb` e `app/views/accounts/show.html.erb`)

Na página **Sua conta**, o usuário tem controle total para:
1. Criar ou trocar sua **Senha exclusiva do PSI Tributos** (para nunca ficar dependente só do Google).
2. Vincular o Google estando logado (mantendo a senha atual sem precisar recriá-la).
3. Desativar a senha local caso queira usar exclusivamente a autenticação do Google.

```ruby
# app/controllers/accounts_controller.rb

def update_password
  # Se já existe uma senha local configurada, exige a senha atual para trocá-la
  if current_user.password_configured?
    unless User.authenticate_by_password(current_user.email, params[:current_password])
      redirect_to account_path, alert: "A senha atual não confere."
      return
    end
  end

  if params[:password].blank?
    redirect_to account_path, alert: "Informe a nova senha."
    return
  end

  if current_user.update(password: params[:password], password_confirmation: params[:password_confirmation])
    current_user.rotate_session_token!
    redirect_to begin_session(current_user), notice: "Senha exclusiva do PSI Tributos salva. As outras sessões foram encerradas."
  else
    redirect_to account_path, alert: current_user.errors.full_messages.to_sentence
  end
end
```

Na view `app/views/accounts/show.html.erb`, o texto deixa explícito que a senha é exclusiva da plataforma (eliminando qualquer confusão com a senha do Gmail):

```erb
<dl>
  <div>
    <dt>Login com Google</dt>
    <dd><%= current_user.google_linked? ? "Vinculado" : "Não vinculado" %></dd>
  </div>
  <div>
    <dt>Senha exclusiva do PSI Tributos</dt>
    <dd><%= current_user.password_configured? ? "Ativa" : "Não configurada (acesso somente via Google)" %></dd>
  </div>
</dl>

<% if !current_user.google_linked? && ENV["GOOGLE_CLIENT_ID"].present? && ENV["GOOGLE_CLIENT_SECRET"].present? %>
  <%= button_to "Vincular minha conta ao Google", "/auth/google_oauth2", class: "button ghost", form_class: "google-form" %>
<% end %>
```

---

## 5. Acesso Administrativo aos Feedbacks (`vitordebrito23@gmail.com`)

Para que o administrador **`vitordebrito23@gmail.com`** (logado tanto via Google quanto via e-mail e senha vinculada) tenha acesso exclusivo às sugestões de melhorias enviadas pelos usuários na tabela `feedbacks`, a implementação também não exige novas migrations nem gems extras.

### Como funciona a regra de permissão

Como o e-mail no modelo `User` é sempre normalizado (`downcase` e `strip`) e validado (seja pelo OAuth do Google com `email_verified: true` ou pelo login com senha), podemos definir a verificação de administrador diretamente no modelo [`User`](../app/models/user.rb).

### Passo 1: Definir o e-mail administrador no modelo `User` (`app/models/user.rb`)

```ruby
# app/models/user.rb

class User < ApplicationRecord
  ADMIN_EMAIL = "vitordebrito23@gmail.com".freeze

  # ... código existente ...

  def admin?
    email == ADMIN_EMAIL
  end
end
```

> **Segurança:** Caso o cadastro aberto por senha não tenha confirmação por e-mail, recomenda-se que a conta `vitordebrito23@gmail.com` seja criada ou vinculada via Google (`google_uid.present?`) ou já esteja previamente cadastrada pelo próprio administrador, garantindo que ninguém mais possa registrar esse endereço.

---

### Passo 2: Criar a rota e a ação de listagem no `FeedbacksController`

Em [`config/routes.rb`](../config/routes.rb), expomos o `index` apenas para leitura dos feedbacks:

```ruby
# config/routes.rb
resources :feedbacks, only: %i[ index create ]
```

Em [`app/controllers/feedbacks_controller.rb`](../app/controllers/feedbacks_controller.rb), restringimos a ação `index` exclusivamente ao usuário `admin?`:

```ruby
# app/controllers/feedbacks_controller.rb

class FeedbacksController < ApplicationController
  before_action :require_admin, only: :index

  rate_limit to: 8, within: 3.minutes, only: :create, by: -> { request.remote_ip },
    store: RATE_LIMIT_STORE,
    with: -> { redirect_back fallback_location: root_path, alert: "Muitos comentários em seguida. Espere alguns minutos." }

  def index
    @feedbacks = Feedback.includes(:user).order(created_at: :desc)
  end

  def create
    feedback = current_user.feedbacks.new(feedback_params)
    if feedback.save
      redirect_back fallback_location: root_path, notice: "Comentário enviado. Obrigado pela sugestão."
    else
      redirect_back fallback_location: root_path, alert: feedback.errors.full_messages.to_sentence
    end
  end

  private
    def require_admin
      return if current_user&.admin?

      redirect_to root_path, alert: "Acesso restrito ao administrador."
    end

    def feedback_params
      params.require(:feedback).permit(:message)
    end
end
```

---

### Passo 3: Criar a tela de visualização de feedbacks (`app/views/feedbacks/index.html.erb`) e link no menu

Na barra de navegação em [`app/views/layouts/application.html.erb`](../app/views/layouts/application.html.erb), o link **Feedbacks** só aparece quando `vitordebrito23@gmail.com` estiver logado:

```erb
<% if current_user %>
  <% if current_user.admin? %>
    <%= nav_link "Feedbacks", feedbacks_path %>
  <% end %>
  <%= nav_link "Conta", account_path %>
  <%= button_to "Sair", logout_path, method: :delete, class: "nav-button", form_class: "nav-form" %>
<% end %>
```

E na view `app/views/feedbacks/index.html.erb`:

```erb
<% content_for(:title) { "Sugestões e Feedbacks" } %>

<section class="panel">
  <p class="eyebrow">Administração (<%= current_user.email %>)</p>
  <h1>Sugestões de melhorias dos usuários</h1>
  <p class="lede">Total de sugestões recebidas: <%= @feedbacks.size %></p>

  <% if @feedbacks.any? %>
    <div class="feedback-list">
      <% @feedbacks.each do |feedback| %>
        <article class="feedback-item">
          <header>
            <strong><%= feedback.user.name %></strong>
            <span>(<%= feedback.user.email %>)</span>
            <time datetime="<%= feedback.created_at.iso8601 %>">
              <%= l(feedback.created_at, format: :short) %>
            </time>
          </header>
          <p><%= feedback.message %></p>
        </article>
      <% end %>
    </div>
  <% else %>
    <p>Nenhuma sugestão enviada até o momento.</p>
  <% end %>
</section>
```

---

## 6. Chaves Primárias com UUID v7 (Proteção contra Enumeração de URL / IDOR)

Atualmente, as tabelas (`users`, `simulations`, `checklists`, `feedbacks`, `tax_premises`) utilizam chaves primárias inteiras sequenciais (`bigint`: `1, 2, 3...`). Isso expõe rotas como `/simulations/42` ou `/checklists/15` a tentativas de **ataques de enumeração de caminhos na URL (IDOR / Path Enumeration)**, onde um invasor tenta adivinhar IDs sequenciais na barra de endereços ou descobre o volume de cadastros e simulações do sistema.

### Por que escolher o UUID v7?

O **UUID v7** (padronizado na RFC 9562 e nativo no **Ruby 3.3+ / 3.4** via `SecureRandom.uuid_v7`) une o melhor dos dois mundos:
1. **Segurança máxima na URL (128 bits com entropia criptográfica)**: Impossível de adivinhar ou iterar sequencialmente na URL (`/simulations/01937b6e-4f2a-7b3c-9d1e-8f4a2c1b0e9d`).
2. **Ordenação cronológica nativa (`time-ordered`)**: Os primeiros 48 bits contêm o timestamp em milissegundos. Diferente do UUID v4 (totalmente aleatório, que fragmenta índices B-Tree no PostgreSQL), o **UUID v7 mantém inserções sequenciais no índice do banco**, preservando alta performance de escrita e permitindo ordenar por `id` na mesma ordem de criação.
3. **Zero gems extras**: Como o projeto utiliza **Ruby 3.4**, o método `SecureRandom.uuid_v7` já vem embutido na biblioteca padrão do Ruby, funcionando de forma idêntica tanto no **PostgreSQL** (desenvolvimento/produção) quanto no fallback **SQLite** (container Vercel).

---

### Passo 1: Gerar UUID v7 automaticamente no `ApplicationRecord` (`app/models/application_record.rb`)

Ao centralizar a geração no `ApplicationRecord`, qualquer registro criado (`User`, `Simulation`, `Checklist`, `Feedback`, `TaxPremise`) recebe automaticamente um UUID v7 antes de ser salvo:

```ruby
# app/models/application_record.rb

class ApplicationRecord < ActiveRecord::Base
  primary_abstract_class

  before_create :assign_uuid_v7

  private
    def assign_uuid_v7
      return unless has_attribute?(:id) && id.blank?

      self.id = SecureRandom.uuid_v7
    end
end
```

---

### Passo 2: Configurar os geradores do Rails para usar UUID por padrão (`config/application.rb`)

Para que toda futura migration gerada pelo Rails já utilize chave primária UUID:

```ruby
# config/application.rb

config.generators do |g|
  g.orm :active_record, primary_key_type: :uuid
end
```

---

### Passo 3: Estrutura das Tabelas e Chaves Estrangeiras com UUID v7 (`db/migrate/...`)

Como o projeto suporta tanto **PostgreSQL** quanto **SQLite** (na Vercel quando `DATABASE_URL` não está definido), definir `id: :string, limit: 36` (ou `id: :uuid` no PostgreSQL) para as chaves primárias e estrangeiras garante compatibilidade total entre os dois bancos:

```ruby
class ConvertTablesToUuidV7 < ActiveRecord::Migration[8.0]
  def change
    # Exemplo da estrutura das tabelas com UUID v7 como Primary Key e Foreign Key
    create_table :users, id: false do |t|
      t.string :id, limit: 36, primary_key: true, null: false
      t.string :name, null: false
      t.string :email, null: false
      t.string :password_digest
      t.string :provider, default: "password", null: false
      t.string :google_uid
      t.string :session_token, null: false
      t.datetime :consent_at, null: false
      t.string :consent_version, null: false
      t.timestamps
    end

    create_table :tax_premises, id: false do |t|
      t.string :id, limit: 36, primary_key: true, null: false
      # ... demais colunas de tax_premises ...
    end

    create_table :simulations, id: false do |t|
      t.string :id, limit: 36, primary_key: true, null: false
      t.string :user_id, limit: 36, null: false
      t.string :tax_premise_id, limit: 36, null: false
      # ... demais colunas de simulations ...
      t.timestamps
    end

    create_table :checklists, id: false do |t|
      t.string :id, limit: 36, primary_key: true, null: false
      t.string :user_id, limit: 36, null: false
      # ... demais colunas de checklists ...
      t.timestamps
    end

    create_table :feedbacks, id: false do |t|
      t.string :id, limit: 36, primary_key: true, null: false
      t.string :user_id, limit: 36, null: false
      t.text :message, null: false
      t.timestamps
    end

    add_foreign_key :simulations, :users
    add_foreign_key :simulations, :tax_premises
    add_foreign_key :checklists, :users
    add_foreign_key :feedbacks, :users
  end
end
```

---

### Passo 4: Dupla Camada de Proteção nos Controllers (Escopo do Usuário + Validação de Formato UUID v7 na Rota)

Além de o projeto já buscar simulações e checklists dentro do escopo do usuário autenticado (`current_user.simulations.find(params[:id])`), podemos bloquear na própria rota (`config/routes.rb`) qualquer tentativa de acessar URLs com IDs que não estejam no formato estrito de UUID v7, barrando scanners automatizados antes mesmo de consultar o banco de dados:

```ruby
# config/routes.rb

UUID_V7_REGEX = /[0-9a-f]{8}-[0-9a-f]{4}-7[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}/i

Rails.application.routes.draw do
  # ... rotas de autenticação ...

  resources :feedbacks, only: %i[ index create ]
  resources :simulations, only: %i[ index create show destroy ], constraints: { id: UUID_V7_REGEX }
  resources :checklists, only: %i[ new create show ], constraints: { id: UUID_V7_REGEX }
end
```

Com essa restrição (`constraints: { id: UUID_V7_REGEX }`):
- Se alguém tentar acessar `/simulations/1`, `/simulations/2` ou injetar payloads na URL (`/simulations/../../etc`), o roteador do Rails rejeita a requisição imediatamente com `404 Not Found` sem sequer abrir uma query SQL no banco.
- Mesmo que alguém conheça um UUID v7 válido de outro usuário, `current_user.simulations.find(params[:id])` garante que o registro só é retornado se pertencer ao `session[:user_id]` autenticado.

---

## 7. Resumo Geral da Arquitetura Recomendada

| Critério | Avaliação |
| :--- | :--- |
| **Complexidade de implementação** | **Baixa** (usa recursos nativos do Rails 8 e `SecureRandom.uuid_v7` do Ruby 3.4, sem nenhuma gem extra). |
| **Chaves Primárias e URLs (`UUID v7`)** | **Blindadas** contra ataques de enumeração de URL (IDOR), com `constraints` de rota e escopo `current_user`, mantendo ordenação cronológica em índices B-Tree. |
| **Acesso Admin (`vitordebrito23@gmail.com`)** | Verificado via `current_user.admin?`, liberando a rota `/feedbacks` tanto quando você logar pelo botão do Google quanto pela senha vinculada. |
| **Proteção Anti-Hijacking e Força Bruta** | Vínculo Google invalida senhas pré-cadastradas não verificadas, rotaciona `session_token` e aplica Rate Limiting duplo (por IP e por e-mail). |


