class Feedback < ApplicationRecord
  belongs_to :user

  before_validation :clean_message

  validates :message,
    presence: { message: "escreva o comentário" },
    length: {
      minimum: 8,
      maximum: 1000,
      too_short: "precisa ter pelo menos 8 caracteres",
      too_long: "pode ter no máximo 1000 caracteres"
    }

  scope :recent, -> { order(created_at: :desc).limit(5) }

  private
    def clean_message
      cleaned = ActionController::Base.helpers.strip_tags(message.to_s)
      cleaned = cleaned.gsub(/[[:cntrl:]]/, "").gsub(/javascript\s*:/i, "").strip
      self.message = cleaned
    end
end
