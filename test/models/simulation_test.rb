require "test_helper"

class SimulationTest < ActiveSupport::TestCase
  test "aceita valor brasileiro e grava o resultado da cartilha" do
    simulation = Simulation.create!(
      tax_premise: tax_premises(:regular_2027),
      amount: "R$ 150,00",
      quantity: 1,
      period: "session",
      pass_through: true
    )

    assert_equal BigDecimal("150.0"), simulation.amount
    assert_equal BigDecimal("6.78"), simulation.tax_total
    assert_equal BigDecimal("156.78"), simulation.patient_pays
    assert_equal "unknown", simulation.nano_status
  end

  test "entende milhar com ponto, como na cartilha" do
    simulation = Simulation.create!(
      tax_premise: tax_premises(:regular_2027),
      amount: "6.000",
      period: "month",
      pass_through: true
    )

    assert_equal BigDecimal("6000.0"), simulation.amount
    assert_equal BigDecimal("271.20"), simulation.tax_total
    assert_equal BigDecimal("678.00"), simulation.tax_without_reduction
  end

  test "exige valor maior que zero" do
    simulation = Simulation.new(
      tax_premise: tax_premises(:regular_2027),
      amount: "0",
      period: "month",
      pass_through: false
    )

    assert_not simulation.valid?
    assert_includes simulation.errors[:amount], "precisa ser maior que zero"
  end

  test "mostra a alternativa de preco sem gravar outra simulacao" do
    simulation = Simulation.create!(
      tax_premise: tax_premises(:regular_2027),
      amount: "150",
      period: "session",
      pass_through: true
    )

    assert_equal BigDecimal("143.51"), simulation.opposite.psychologist_keeps
    assert_equal 1, Simulation.count
  end
end
