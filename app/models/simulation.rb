class Simulation < ApplicationRecord
  PERIODS = {
    "session" => "Uma sessão",
    "month" => "Um mês de atendimentos",
    "year" => "Um ano de atendimentos"
  }.freeze

  NANO_STATUSES = %w[within above unknown].freeze

  EXAMPLES = [
    { label: "Sessão de R$ 150", amount: "150", period: "session", quantity: 1 },
    { label: "Mês de R$ 3.000", amount: "3000", period: "month", quantity: 1 },
    { label: "Mês de R$ 6.000", amount: "6000", period: "month", quantity: 1 },
    { label: "Mês de R$ 10.000", amount: "10000", period: "month", quantity: 1 }
  ].freeze

  include DecimalInput

  belongs_to :tax_premise
  belongs_to :user, optional: true

  parses_decimal :amount, :monthly_revenue

  attribute :quantity, :integer, default: 1
  attribute :period, :string, default: "session"
  attribute :pass_through, :boolean, default: true

  before_validation :fill_defaults
  before_validation :snapshot_calculation

  validates :tax_premise, presence: true
  validates :amount, presence: { message: "informe o valor" }, numericality: { greater_than: 0, message: "precisa ser maior que zero" }
  validates :quantity, numericality: { only_integer: true, greater_than: 0, message: "precisa ser pelo menos 1" }
  validates :period, inclusion: { in: PERIODS.keys, message: "escolha sessão, mês ou ano" }
  validates :pass_through, inclusion: { in: [ true, false ] }
  validates :monthly_revenue, numericality: { greater_than_or_equal_to: 0, message: "não pode ser negativo" }, allow_nil: true
  validates :nano_status, inclusion: { in: NANO_STATUSES }, if: :calculable?

  scope :recent, -> { order(created_at: :desc).limit(8) }

  def opposite
    Tax::Calculator.call(
      premise: tax_premise,
      amount: amount,
      quantity: quantity,
      period: period,
      pass_through: !pass_through,
      monthly_revenue: monthly_revenue
    )
  end

  def pricing_sentence
    if pass_through
      "O tributo fica por fora. O valor combinado permanece e o paciente paga a diferença."
    else
      "O tributo sai de dentro do valor combinado. O paciente paga o mesmo preço e o líquido é menor."
    end
  end

  private
    def fill_defaults
      self.quantity = 1 if quantity.blank?
      self.period = "session" if period.blank?
      self.pass_through = true if pass_through.nil?
    end

    def snapshot_calculation
      return unless calculable?

      result = Tax::Calculator.call(
        premise: tax_premise,
        amount: amount,
        quantity: quantity,
        period: period,
        pass_through: pass_through,
        monthly_revenue: monthly_revenue
      )
      assign_attributes(result.to_h.except(:monthly_revenue))
    end

    def calculable?
      tax_premise.present? && amount.present? && amount.to_d.positive? && quantity.to_i.positive? && PERIODS.key?(period)
    end
end
