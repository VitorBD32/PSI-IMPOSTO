class TaxPremise < ApplicationRecord
  has_many :simulations, dependent: :restrict_with_error

  validates :year, presence: true, uniqueness: true, numericality: { only_integer: true }
  validates :name, :summary, :legal_basis, presence: true
  validates :cbs_gross, :ibs_gross, numericality: { greater_than_or_equal_to: 0 }
  validates :reduction_factor, numericality: { greater_than: 0, less_than_or_equal_to: 1 }
  validates :nano_annual_limit, numericality: { greater_than: 0 }
  validates :applies_reduction, :informative_only, :featured, inclusion: { in: [ true, false ] }

  scope :ordered, -> { order(year: :desc) }

  def self.current
    find_by(featured: true) || ordered.first
  end

  def effective_cbs_rate
    cbs_gross.to_d * applied_factor
  end

  def effective_ibs_rate
    ibs_gross.to_d * applied_factor
  end

  def applied_factor
    applies_reduction ? reduction_factor.to_d : BigDecimal("1")
  end
end
