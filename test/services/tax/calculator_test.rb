require "test_helper"

class Tax::CalculatorTest < ActiveSupport::TestCase
  test "sessao de 150 com repasse reproduz a cartilha" do
    result = calculate(amount: "150", period: "session")

    assert_equal money("6.72"), result.cbs_amount
    assert_equal money("0.06"), result.ibs_amount
    assert_equal money("6.78"), result.tax_total
    assert_equal money("156.78"), result.patient_pays
    assert_equal money("150.00"), result.psychologist_keeps
    assert_equal "unknown", result.nano_status
  end

  test "meses da cartilha com repasse" do
    expected = {
      "3000" => [ "134.40", "1.20", "135.60", "3135.60" ],
      "6000" => [ "268.80", "2.40", "271.20", "6271.20" ],
      "10000" => [ "448.00", "4.00", "452.00", "10452.00" ]
    }

    expected.each do |amount, (cbs, ibs, tax, patient)|
      result = calculate(amount: amount, period: "month")
      assert_equal money(cbs), result.cbs_amount, amount
      assert_equal money(ibs), result.ibs_amount, amount
      assert_equal money(tax), result.tax_total, amount
      assert_equal money(patient), result.patient_pays, amount
    end
  end

  test "mes de 6000 sem a reducao pagaria 678" do
    result = calculate(amount: "6000", period: "month")

    assert_equal money("678.00"), result.tax_without_reduction
  end

  test "sem repasse o tributo sai de dentro do preco" do
    session = calculate(amount: "150", period: "session", pass_through: false)
    month = calculate(amount: "3000", period: "month", pass_through: false)
    larger = calculate(amount: "6000", period: "month", pass_through: false)

    assert_equal money("143.51"), session.psychologist_keeps
    assert_equal money("150.00"), session.patient_pays
    assert_equal money("6.49"), session.tax_total
    assert_equal session.tax_total, session.cbs_amount + session.ibs_amount

    assert_equal money("2870.26"), month.psychologist_keeps
    assert_equal money("5740.53"), larger.psychologist_keeps
  end

  test "vinte sessoes de 150 equivalem ao mes de 3000" do
    sessions = calculate(amount: "150", quantity: 20, period: "session")
    month = calculate(amount: "3000", period: "month")

    assert_equal month.tax_total, sessions.tax_total
    assert_equal month.patient_pays, sessions.patient_pays
  end

  test "faturamento mensal compara com o teto de 40500" do
    within = calculate(amount: "150", period: "session", monthly_revenue: "3375")
    above = calculate(amount: "6000", period: "month")

    assert_equal "within", within.nano_status
    assert_equal money("40500.00"), within.annual_revenue
    assert_equal "above", above.nano_status
    assert_equal money("72000.00"), above.annual_revenue
  end

  test "cenario de 2026 nao aplica a reducao e marca o limite" do
    result = Tax::Calculator.call(
      premise: tax_premises(:informative_2026),
      amount: "1000",
      quantity: 1,
      period: "month",
      pass_through: true
    )

    assert_equal money("9.00"), result.cbs_amount
    assert_equal money("1.00"), result.ibs_amount
    assert_equal result.tax_total, result.tax_without_reduction
  end

  test "rejeita valor que nao da para calcular" do
    assert_raises(ArgumentError) { calculate(amount: "0") }
    assert_raises(ArgumentError) { calculate(amount: "150", quantity: 0) }
    assert_raises(ArgumentError) { calculate(amount: "150", period: "semana") }
  end

  private
    def calculate(amount:, period: "session", quantity: 1, pass_through: true, monthly_revenue: nil)
      Tax::Calculator.call(
        premise: tax_premises(:regular_2027),
        amount: amount,
        quantity: quantity,
        period: period,
        pass_through: pass_through,
        monthly_revenue: monthly_revenue
      )
    end

    def money(value)
      BigDecimal(value)
    end
end
