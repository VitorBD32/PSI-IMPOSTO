class SessionsController < ApplicationController
  skip_before_action :require_authentication

  rate_limit to: 8, within: 3.minutes, only: :create, by: -> { request.remote_ip },
    store: RATE_LIMIT_STORE,
    with: -> { redirect_to login_path, alert: "Muitas tentativas. Espere alguns minutos e tente de novo." }

  rate_limit to: 6, within: 5.minutes, only: :create, by: -> { params[:email].to_s.strip.downcase.presence || request.remote_ip },
    store: RATE_LIMIT_STORE,
    with: -> { redirect_to login_path, alert: "Muitas tentativas para este e-mail. Aguarde alguns minutos ou entre com o Google." }

  def new
    redirect_to root_path if current_user
    @entry_page = true
    @entry_scene = "scene-chair"
  end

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

  def destroy
    current_user&.rotate_session_token!
    reset_session
    redirect_to login_path, notice: "Você saiu da conta."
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

  def failure
    redirect_to login_path, alert: "O Google não concluiu o login. Tente de novo ou use e-mail e senha."
  end
end
