require "test_helper"

class SecurityPenetrationTest < ActionDispatch::IntegrationTest
  test "visitante nao grava calculo nem checklist" do
    assert_no_difference -> { Simulation.count } do
      post simulations_path, params: {
        simulation: {
          amount: "150",
          quantity: 1,
          period: "session",
          pass_through: true,
          tax_premise_id: tax_premises(:regular_2027).id
        }
      }
    end
    assert_redirected_to login_path

    assert_no_difference -> { Checklist.count } do
      post checklists_path, params: {
        checklist: {
          receita_saude: true,
          carne_leao: true,
          income_tax_filed: true,
          iss_current: true,
          inss_individual: true
        }
      }
    end
    assert_redirected_to login_path
  end

  test "uma conta nao le nem apaga o calculo de outra" do
    foreign = Simulation.create!(
      user: users(:bia),
      tax_premise: tax_premises(:regular_2027),
      amount: "150",
      period: "session",
      pass_through: true
    )
    sign_in

    get simulation_path(foreign)
    assert_response :not_found

    assert_no_difference -> { Simulation.count } do
      delete simulation_path(foreign)
    end
    assert_response :not_found
    assert Simulation.exists?(foreign.id)
  end

  test "cadastro ignora campos privilegiados" do
    assert_difference -> { User.count }, 1 do
      post signup_path, params: {
        user: {
          name: "Nova Pessoa",
          email: "nova@example.com",
          password: "senha-segura-12",
          password_confirmation: "senha-segura-12",
          accepted_privacy: "1",
          adult: "1",
          provider: "google",
          google_uid: "atacante",
          password_digest: "nao-hash",
          session_token: "roubado",
          consent_version: "falsa"
        }
      }
    end

    user = User.find_by!(email: "nova@example.com")
    assert_equal "password", user.provider
    assert_nil user.google_uid
    assert_equal User::CONSENT_VERSION, user.consent_version
    assert user.authenticate("senha-segura-12")
    assert_not_equal "roubado", user.session_token
  end

  test "campo escondido nao cria conta" do
    assert_no_difference -> { User.count } do
      post signup_path, params: {
        fax_number: "bot",
        user: {
          name: "Bot",
          email: "bot@example.com",
          password: "senha-segura-12",
          password_confirmation: "senha-segura-12",
          accepted_privacy: "1",
          adult: "1"
        }
      }
    end
    assert_redirected_to login_path
  end

  test "login troca a sessao e recusa endereco externo" do
    get login_path
    session[:user_id] = users(:bia).id
    session[:session_token] = users(:bia).session_token
    session[:return_to] = "https://evil.example/roubo"

    post login_path, params: { email: users(:ana).email, password: "senha-segura-12" }

    assert_redirected_to root_path
    assert_equal users(:ana).id, session[:user_id]
    assert_equal users(:ana).session_token, session[:session_token]
  end

  test "falha de login nao devolve a senha" do
    post login_path, params: { email: users(:ana).email, password: "senha-muito-especifica" }
    follow_redirect!

    assert_match "E-mail ou senha do PSI Tributos não conferem", response.body
    assert_no_match "senha-muito-especifica", response.body
  end

  test "post de login sem token csrf e recusado" do
    ActionController::Base.allow_forgery_protection = true
    get login_path
    post login_path, params: { email: users(:ana).email, password: "senha-segura-12" }
    assert_response :unprocessable_entity
  ensure
    ActionController::Base.allow_forgery_protection = false
  end

  test "nome com script nao e executavel na conta" do
    users(:ana).update!(name: "<script>alert(1)</script>")
    sign_in

    get account_path
    assert_response :success
    assert_no_match "<script>alert(1)</script>", response.body
    assert_match "&lt;script&gt;", response.body
  end

  test "exportacao traz so os dados da conta autenticada" do
    Simulation.create!(
      user: users(:bia),
      tax_premise: tax_premises(:regular_2027),
      amount: "9999",
      period: "month",
      pass_through: true
    )
    sign_in

    get account_export_path
    assert_response :success
    assert_equal "application/json", response.media_type
    assert_match "attachment", response.headers["Content-Disposition"]
    assert_match "ana@example.com", response.body
    assert_no_match "bia@example.com", response.body
    assert_no_match "9999", response.body
    assert_no_match "password_digest", response.body
    assert_no_match users(:ana).password_digest, response.body
    assert_no_match users(:ana).session_token, response.body
  end

  test "apagar a conta exige confirmacao e remove os calculos" do
    sign_in
    Simulation.create!(
      user: users(:ana),
      tax_premise: tax_premises(:regular_2027),
      amount: "150",
      period: "session",
      pass_through: true
    )

    assert_no_difference -> { User.count } do
      delete account_path, params: { confirmation: "apagar" }
    end
    assert_redirected_to account_path

    assert_difference -> { User.count }, -1 do
      delete account_path, params: { confirmation: "APAGAR" }
    end
    assert_redirected_to login_path
    assert_equal 0, Simulation.where(user_id: users(:ana).id).count
  end

  test "troca de senha invalida a sessao anterior" do
    sign_in
    previous_cookie = cookies["_psi_imposto_session"]

    patch account_password_path, params: {
      current_password: "senha-segura-12",
      password: "outra-senha-123",
      password_confirmation: "outra-senha-123"
    }

    assert_not_equal previous_cookie, cookies["_psi_imposto_session"]
    assert_equal users(:ana).reload.session_token, session[:session_token]

    cookies["_psi_imposto_session"] = previous_cookie
    get account_path
    assert_redirected_to login_path
  end

  test "google novo pede consentimento e nao grava token" do
    mock_google(uid: "google-uid-1", email: "google@example.com", verified: true, token: "token-que-nao-pode-ser-gravado")

    post "/auth/google_oauth2"
    follow_redirect!
    assert_redirected_to google_signup_path
    follow_redirect!
    assert_match "google@example.com", response.body
    assert_no_match "token-que-nao-pode-ser-gravado", response.body
    assert_nil User.find_by(email: "google@example.com")

    post google_signup_path, params: {
      user: { accepted_privacy: "1", adult: "1", email: "atacante@example.com", google_uid: "outro" }
    }

    user = User.find_by!(email: "google@example.com")
    assert_equal "google", user.provider
    assert_equal "google-uid-1", user.google_uid
    assert_nil user.password_digest
    assert_not_includes user.attributes.values.map(&:to_s).join, "token-que-nao-pode-ser-gravado"
  end

  test "google sem e-mail verificado nao cria conta" do
    mock_google(uid: "google-uid-2", email: "novo@example.com", verified: false, token: "segredo")

    post "/auth/google_oauth2"
    follow_redirect!
    assert_redirected_to login_path
    assert_nil User.find_by(email: "novo@example.com")
  end

  test "google vincula conta sem senha verificada removendo senha antiga (anti-hijacking)" do
    previous_token = users(:ana).session_token
    mock_google(uid: "google-uid-3", email: users(:ana).email, verified: true, token: "segredo")

    post "/auth/google_oauth2"
    follow_redirect!
    assert_redirected_to root_path

    ana = users(:ana).reload
    assert_equal "google-uid-3", ana.google_uid
    assert_equal "google", ana.provider
    assert_nil ana.password_digest
    assert_not_equal previous_token, ana.session_token
    assert_nil User.authenticate_by_password(ana.email, "senha-segura-12")
  end

  test "usuario logado vincula google mantendo senha local (login hibrido)" do
    sign_in users(:ana)
    previous_token = users(:ana).session_token
    mock_google(uid: "google-uid-hybrid", email: users(:ana).email, verified: true, token: "segredo")

    post "/auth/google_oauth2"
    follow_redirect!
    assert_redirected_to root_path

    ana = users(:ana).reload
    assert_equal "google-uid-hybrid", ana.google_uid
    assert ana.password_configured?
    assert_not_equal previous_token, ana.session_token
    assert_equal ana, User.authenticate_by_password(ana.email, "senha-segura-12")
  end

  test "conta google pode criar senha local e depois desativar senha ou desvincular google" do
    mock_google(uid: "google-uid-local", email: "hibrida@example.com", verified: true, token: "segredo")
    post "/auth/google_oauth2"
    follow_redirect!
    post google_signup_path, params: { user: { accepted_privacy: "1", adult: "1" } }

    user = User.find_by!(email: "hibrida@example.com")
    assert user.google_linked?
    assert_not user.password_configured?

    patch account_password_path, params: {
      password: "nova-senha-segura-12",
      password_confirmation: "nova-senha-segura-12"
    }
    assert_redirected_to root_path
    assert user.reload.password_configured?
    assert_equal user, User.authenticate_by_password(user.email, "nova-senha-segura-12")

    delete account_google_path
    assert_redirected_to root_path
    assert_not user.reload.google_linked?
    assert user.password_configured?
  end

  test "rotas bloqueiam ids numericos sequenciais e exigem uuid v7" do
    sign_in
    simulation = Simulation.create!(
      user: users(:ana),
      tax_premise: tax_premises(:regular_2027),
      amount: "150",
      period: "session",
      pass_through: true
    )

    assert_match(/\A[0-9a-f]{8}-[0-9a-f]{4}-7[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}\z/i, simulation.id)

    get "/simulations/1"
    assert_response :not_found

    get "/checklists/1"
    assert_response :not_found

    get simulation_path(simulation)
    assert_response :success
  end

  test "mensagem de falha do google nao entra na pagina" do
    get "/auth/failure", params: { message: "<script>alert(1)</script>" }
    follow_redirect!
    assert_no_match "<script>alert(1)</script>", response.body
    assert_match "O Google não concluiu o login", response.body
  end

  test "confirmacao do google expira" do
    get login_path
    session[:google_signup] = {
      "uid" => "google-uid-4",
      "email" => "expirado@example.com",
      "name" => "Expira",
      "issued_at" => 20.minutes.ago.to_i
    }

    get google_signup_path
    assert_redirected_to login_path
  end

  test "cabecalhos bloqueiam incorporacao e conteudo ativo" do
    get login_path

    policy = response.headers["Content-Security-Policy"]
    assert_includes policy, "object-src 'none'"
    assert_includes policy, "frame-ancestors 'none'"
    assert_includes policy, "script-src 'self'"
    assert_equal "nosniff", response.headers["X-Content-Type-Options"]
    assert_equal "DENY", response.headers["X-Frame-Options"]
    assert_equal "strict-origin-when-cross-origin", response.headers["Referrer-Policy"]
    assert_includes response.headers["Permissions-Policy"], "camera=()"
  end

  test "cookie de sessao e httponly e samesite" do
    post login_path, params: { email: users(:ana).email, password: "senha-segura-12" }
    header = response.headers["Set-Cookie"].to_s.downcase

    assert_includes header, "httponly"
    assert_includes header, "samesite=lax"
    assert_no_match(/;\s*secure/i, header)
    assert_equal Rails.env.production?, Rails.application.config.session_options[:secure]
  end

  test "filtro de log esconde senha e-mail e token" do
    filtered = ActiveSupport::ParameterFilter.new(Rails.application.config.filter_parameters).filter(
      email: "ana@example.com",
      password: "segredo",
      session_token: "abc",
      code: "oauth-code"
    )

    assert_equal "[FILTERED]", filtered[:password]
    assert_equal "[FILTERED]", filtered[:email]
    assert_equal "[FILTERED]", filtered[:session_token]
    assert_equal "[FILTERED]", filtered[:code]
  end

  test "muitas tentativas de login sao bloqueadas" do
    8.times do
      post login_path, params: { email: users(:ana).email, password: "errada-senha-12" }
      assert_redirected_to login_path
    end

    post login_path, params: { email: users(:ana).email, password: "senha-segura-12" }
    follow_redirect!
    assert_match "Muitas tentativas", response.body
    assert_nil session[:user_id]
  end

  private
    def mock_google(uid:, email:, verified:, token:)
      OmniAuth.config.mock_auth[:google_oauth2] = OmniAuth::AuthHash.new(
        provider: "google_oauth2",
        uid: uid,
        info: { email: email, name: "Pessoa Google", email_verified: verified },
        extra: { raw_info: { email_verified: verified } },
        credentials: { token: token }
      )
    end
end
