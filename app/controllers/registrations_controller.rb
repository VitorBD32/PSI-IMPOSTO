class RegistrationsController < ApplicationController
  skip_before_action :require_authentication

  rate_limit to: 8, within: 3.minutes, only: :create, by: -> { request.remote_ip },
    store: RATE_LIMIT_STORE,
    with: -> { redirect_to signup_path, alert: "Muitas tentativas. Espere alguns minutos e tente de novo." }

  def new
    redirect_to root_path if current_user
    @user = User.new
    use_entry_scene
  end

  def create
    if params[:fax_number].present?
      redirect_to login_path, notice: "Se os dados estiverem certos, a conta fica pronta para entrar."
      return
    end

    use_entry_scene
    @user = build_password_user
    if @user.save
      redirect_to begin_session(@user), notice: "Conta criada. Os cálculos ficam só com você."
    else
      render :new, status: :unprocessable_entity
    end
  rescue ActiveRecord::RecordNotUnique
    @user.errors.add(:email, "já está cadastrado")
    render :new, status: :unprocessable_entity
  end

  def google
    @signup = fresh_google_signup
    if @signup.blank?
      redirect_to login_path, alert: "A confirmação do Google expirou. Tente de novo."
      return
    end

    @user = User.new(name: @signup["name"], email: @signup["email"], provider: "google")
  end

  def google_create
    signup = fresh_google_signup
    if signup.blank?
      redirect_to login_path, alert: "A confirmação do Google expirou. Tente de novo."
      return
    end

    @signup = signup
    @user = User.new(
      name: signup["name"],
      email: signup["email"],
      provider: "google",
      google_uid: signup["uid"],
      adult: params.dig(:user, :adult)
    )
    if params.dig(:user, :accepted_privacy) == "1"
      @user.consent_at = Time.current
      @user.consent_version = User::CONSENT_VERSION
    end

    if @user.save
      session.delete(:google_signup)
      redirect_to begin_session(@user), notice: "Conta criada com o Google. Os cálculos ficam só com você."
    else
      render :google, status: :unprocessable_entity
    end
  rescue ActiveRecord::RecordNotUnique
    redirect_to login_path, alert: "Esse e-mail já tem cadastro. Entre com a senha ou com o Google."
  end

  private
    def build_password_user
      permitted = registration_params
      accepted_privacy = permitted.delete(:accepted_privacy)
      user = User.new(permitted.merge(provider: "password"))
      if accepted_privacy == "1"
        user.consent_at = Time.current
        user.consent_version = User::CONSENT_VERSION
      end
      user
    end

    def registration_params
      params.require(:user).permit(:name, :email, :password, :password_confirmation, :adult, :accepted_privacy)
    end

    def use_entry_scene
      @entry_page = true
      @entry_scene = "scene-sofa"
    end

    def fresh_google_signup
      signup = session[:google_signup]
      return if signup.blank?

      issued_at = signup["issued_at"].to_i
      return if issued_at.zero? || Time.current.to_i - issued_at > 10.minutes.to_i

      signup
    end
end
