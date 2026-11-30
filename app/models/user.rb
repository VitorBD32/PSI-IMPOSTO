class User < ApplicationRecord
  CONSENT_VERSION = "2026-11-30"
  PROVIDERS = %w[password google].freeze

  # Comparação de custo igual quando o e-mail não existe, para não revelar contas pelo tempo de resposta.
  DUMMY_PASSWORD_DIGEST = BCrypt::Password.create(SecureRandom.hex(32)).to_s

  has_secure_password validations: false

  has_many :simulations, dependent: :destroy
  has_many :checklists, dependent: :destroy
  has_many :feedbacks, dependent: :destroy

  attr_accessor :adult

  before_validation :normalize_identity
  before_validation :ensure_session_token, on: :create

  validates :name, presence: { message: "não pode ficar em branco" }, length: { maximum: 120 }
  validates :email, presence: { message: "não pode ficar em branco" },
    format: { with: URI::MailTo::EMAIL_REGEXP, message: "não é um e-mail válido", allow_blank: true },
    uniqueness: { case_sensitive: false, message: "já está cadastrado" },
    length: { maximum: 255 }
  validates :provider, inclusion: { in: PROVIDERS }
  validates :google_uid, presence: true, uniqueness: true, if: -> { provider == "google" }
  validates :session_token, presence: true
  validates :password,
    length: {
      minimum: 12,
      maximum: 72,
      too_short: "precisa ter pelo menos 12 caracteres",
      too_long: "pode ter no máximo 72 caracteres"
    },
    if: :password_required?
  validates :password, confirmation: { message: "não é igual à senha" }, if: -> { password.present? }
  validate :accepted_current_policy, on: :create
  validate :adult_confirmed, on: :create

  def self.authenticate_by_password(email, password)
    user = find_by(email: email.to_s.strip.downcase)
    digest = user&.password_digest.presence || DUMMY_PASSWORD_DIGEST
    matches = BCrypt::Password.new(digest).is_password?(password.to_s)
    user if matches && user&.provider == "password"
  rescue BCrypt::Errors::InvalidHash
    nil
  end

  def rotate_session_token!
    update!(session_token: SecureRandom.hex(32))
  end

  def personal_data
    {
      nome: name,
      email: email,
      provedor: provider,
      consentimento_em: consent_at&.iso8601,
      versao_da_politica: consent_version,
      simulacoes: simulations.order(:id).map { |simulation|
        {
          id: simulation.id,
          valor: simulation.amount.to_s,
          periodo: simulation.period,
          criado_em: simulation.created_at&.iso8601
        }
      },
      checklists: checklists.order(:id).map { |checklist|
        answers = Checklist::QUESTIONS.keys.index_with { |question| checklist.public_send(question) }
        answers.merge(id: checklist.id)
      },
      comentarios: feedbacks.order(:id).map { |feedback|
        { id: feedback.id, mensagem: feedback.message, criado_em: feedback.created_at&.iso8601 }
      }
    }
  end

  private
    def password_required?
      provider == "password" && (password_digest.blank? || !password.nil?)
    end

    def normalize_identity
      self.email = email.to_s.strip.downcase
      self.name = name.to_s.gsub(/[[:cntrl:]]/, "").strip.first(120)
    end

    def ensure_session_token
      self.session_token ||= SecureRandom.hex(32)
    end

    def accepted_current_policy
      return if consent_at.present? && consent_version == CONSENT_VERSION

      errors.add(:consent_version, "precisa ser aceita")
    end

    def adult_confirmed
      return if adult == "1" || adult == true

      errors.add(:base, "A conta é só para maiores de 18 anos.")
    end
end
