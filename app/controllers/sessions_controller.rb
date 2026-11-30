class SessionsController < ApplicationController
  skip_before_action :require_authentication

  rate_limit to: 8, within: 3.minutes, only: :create, by: -> { request.remote_ip },
    store: RATE_LIMIT_STORE,
    with: -> { redirect_to login_path, alert: "Muitas tentativas. Espere alguns minutos e tente de novo." }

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
      redirect_to login_path, alert: "E-mail ou senha não conferem."
    end
  end

  def destroy
    current_user&.rotate_session_token!
    reset_session
    redirect_to login_path, notice: "Você saiu da conta."
  end

  def google
    result = Auth::GoogleCallback.call(request.env["omniauth.auth"])
    case result.status
    when :known
      redirect_to begin_session(result.user), notice: "Você entrou com o Google."
    when :new
      session[:google_signup] = result.signup
      redirect_to google_signup_path
    when :conflict
      redirect_to login_path, alert: "Esse e-mail já tem cadastro com senha. Entre com a senha."
    else
      redirect_to login_path, alert: "O Google não confirmou um e-mail verificado. Use e-mail e senha."
    end
  end

  def failure
    redirect_to login_path, alert: "O Google não concluiu o login. Tente de novo ou use e-mail e senha."
  end
end
