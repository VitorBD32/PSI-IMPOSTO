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
