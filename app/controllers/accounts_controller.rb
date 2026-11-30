class AccountsController < ApplicationController
  rate_limit to: 8, within: 3.minutes, only: %i[update_password destroy], by: -> { request.remote_ip },
    store: RATE_LIMIT_STORE,
    with: -> { redirect_to account_path, alert: "Muitas tentativas. Espere alguns minutos e tente de novo." }

  def show
  end

  def update_password
    unless current_user.provider == "password"
      redirect_to account_path, alert: "Esta conta entra com o Google e não tem senha local."
      return
    end

    unless User.authenticate_by_password(current_user.email, params[:current_password])
      redirect_to account_path, alert: "A senha atual não confere."
      return
    end

    if params[:password].blank?
      redirect_to account_path, alert: "Informe a nova senha."
      return
    end

    if current_user.update(password: params[:password], password_confirmation: params[:password_confirmation])
      current_user.rotate_session_token!
      redirect_to begin_session(current_user), notice: "Senha alterada. As outras sessões foram encerradas."
    else
      redirect_to account_path, alert: current_user.errors.full_messages.to_sentence
    end
  end

  def export
    send_data JSON.pretty_generate(current_user.personal_data),
      filename: "meus-dados-psi-imposto.json",
      type: "application/json",
      disposition: "attachment"
  end

  def destroy
    unless params[:confirmation].to_s == "APAGAR"
      redirect_to account_path, alert: "Digite APAGAR para confirmar a exclusão da conta e dos cálculos."
      return
    end

    current_user.destroy!
    reset_session
    redirect_to login_path, notice: "Conta, cálculos e checklist foram apagados."
  end
end
