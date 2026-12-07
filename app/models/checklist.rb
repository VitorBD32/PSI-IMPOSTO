class Checklist < ApplicationRecord
  include DecimalInput

  belongs_to :user, optional: true

  parses_decimal :amount

  attribute :quantity, :integer, default: 1

  QUESTIONS = {
    receita_saude: "Recibo de toda sessão no Receita Saúde?",
    carne_leao: "Carnê-leão pago todo mês?",
    income_tax_filed: "Declarações de imposto de renda entregues?",
    iss_current: "Cadastro na prefeitura e ISS em dia?",
    inss_individual: "INSS como contribuinte individual?"
  }.freeze

  QUESTIONS.each_key do |question|
    validates question, inclusion: { in: [ true, false ], message: "escolha sim ou não" }
  end

  validate :known_place
  validates :amount, presence: { message: "informe o preço da sessão" }, numericality: { greater_than: 0, message: "precisa ser maior que zero" }
  validates :quantity, numericality: { only_integer: true, greater_than: 0, less_than_or_equal_to: 200, message: "informe as sessões do mês" }
  validates :iss_rate, presence: { message: "informe a alíquota entre 2% e 5%" }, if: :custom_place?
  validates :iss_rate, numericality: { greater_than_or_equal_to: 0.02, less_than_or_equal_to: 0.05, message: "fica entre 2% e 5%" }, allow_nil: true, if: :custom_place?

  before_validation :clear_catalog_iss_rate

  def charge
    Tax::ChecklistCharge.call(checklist: self)
  end

  def iss_percent
    return if iss_rate.nil?

    text = (iss_rate.to_d * 100).to_s("F")
    text = text.sub(/\.0+\z/, "").sub(/(\.\d*?)0+\z/, "\\1")
    text.tr(".", ",")
  end

  def iss_percent=(value)
    parsed = self.class.parse_decimal(value)
    self.iss_rate = parsed.nil? ? nil : BigDecimal(parsed.to_s) / 100
  end

  def pending_questions
    QUESTIONS.select { |question, _label| public_send(question) == false }
  end

  def ready?
    pending_questions.empty?
  end

  private
    def known_place
      errors.add(:place_code, "escolha o município") if Tax::Places.find(place_code).nil?
    end

    def custom_place?
      Tax::Places.find(place_code)&.iss_rate.nil?
    end

    def clear_catalog_iss_rate
      self.iss_rate = nil unless custom_place?
    end
end
