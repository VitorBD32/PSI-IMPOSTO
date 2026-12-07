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
  validates :google_uid, uniqueness: true, allow_nil: true
  validates :google_uid, presence: true, if: -> { provider == "google" && password_digest.blank? }
  validates :session_token, presence: true
  validates :password,
    length: {
      minimum: 12,
      too_short: "precisa ter pelo menos 12 caracteres"
    },
    if: :password_required?
  validates :password, confirmation: { message: "não é igual à senha" }, if: -> { password.present? }
  validate :password_within_bcrypt_byte_limit, if: -> { password.present? }
  validate :accepted_current_policy, on: :create
  validate :adult_confirmed, on: :create

  def self.authenticate_by_password(email, password)
    user = find_by(email: email.to_s.strip.downcase)
    digest = user&.password_digest.presence || DUMMY_PASSWORD_DIGEST
    matches = BCrypt::Password.new(digest).is_password?(password.to_s)
    user if matches && user&.password_digest.present?
  rescue BCrypt::Errors::InvalidHash
    nil
  end

  def google_linked?
    google_uid.present?
  end

  def password_configured?
    password_digest.present?
  end

  def link_google!(uid)
    update!(
      google_uid: uid,
      provider: "google",
      session_token: SecureRandom.hex(32)
    )
  end

  def disable_local_password!
    return false unless google_linked? && password_configured?

    update!(password_digest: nil, provider: "google", session_token: SecureRandom.hex(32))
  end

  def unlink_google!
    return false unless google_linked? && password_configured?

    update!(google_uid: nil, provider: "password", session_token: SecureRandom.hex(32))
  end

  def rotate_session_token!
    update!(session_token: SecureRandom.hex(32))
  end

  def personal_data
    {
      nome: name,
      email: email,
      provedor: provider,
      google_vinculado: google_linked?,
      senha_local_ativa: password_configured?,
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
      (!google_linked? && password_digest.blank?) || !password.nil?
    end

    def password_within_bcrypt_byte_limit
      return if password.to_s.bytesize <= ActiveModel::SecurePassword::MAX_PASSWORD_LENGTH_ALLOWED

      errors.add(:password, "pode ter no máximo 72 bytes")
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
