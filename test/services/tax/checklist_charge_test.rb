require "test_helper"

class Tax::ChecklistChargeTest < ActiveSupport::TestCase
  test "vinte sessoes em sao paulo somam cbs ibs iss e inss e deixam o ir zerado" do
    charge = Tax::ChecklistCharge.call(checklist: checklist(
      place_code: "sao-paulo",
      amount: "150",
      quantity: 20,
      iss_current: true,
      inss_individual: true,
      carne_leao: true,
      income_tax_filed: true
    ))

    assert charge.ok
    assert_equal money("3000.00"), charge.base_amount
    assert_equal money("134.40"), line(charge, "cbs")
    assert_equal money("1.20"), line(charge, "ibs")
    assert_equal money("60.00"), line(charge, "iss")
    assert_equal money("600.00"), line(charge, "inss")
    assert_equal money("0.00"), line(charge, "carne_leao")
    assert_equal money("0.00"), line(charge, "income_tax_filed")
    assert_equal money("3795.60"), charge.patient_pays
    assert_equal money("189.78"), charge.per_session
    assert_match "2%", charge.legal_basis
    assert_match "São Paulo", charge.legal_basis
  end

  test "rio de janeiro cobra iss de 5 por cento no mesmo preco" do
    charge = Tax::ChecklistCharge.call(checklist: checklist(
      place_code: "rio-de-janeiro",
      amount: "150",
      quantity: 20,
      iss_current: true
    ))

    assert_equal money("150.00"), line(charge, "iss")
    assert_equal money("3285.60"), charge.patient_pays
  end

  test "resposta nao deixa o tributo fora da cobranca" do
    charge = Tax::ChecklistCharge.call(checklist: checklist(
      place_code: "sao-paulo",
      amount: "150",
      quantity: 20,
      iss_current: false,
      inss_individual: false,
      carne_leao: false
    ))

    assert_equal money("0.00"), line(charge, "iss")
    assert_equal money("0.00"), line(charge, "inss")
    assert_equal money("3135.60"), charge.patient_pays
  end

  test "mes de 6000 usa a deducao do inss no carne leao" do
    charge = Tax::ChecklistCharge.call(checklist: checklist(
      place_code: "sao-paulo",
      amount: "6000",
      quantity: 1,
      carne_leao: true,
      inss_individual: true,
      iss_current: false
    ))

    assert_equal money("1200.00"), line(charge, "inss")
    assert_equal money("231.52"), line(charge, "carne_leao")
  end

  test "municipio do interior usa a aliquota publicada no painel da nfse" do
    charge = Tax::ChecklistCharge.call(checklist: checklist(
      place_code: "3500105",
      amount: "150",
      quantity: 20,
      iss_current: true,
      inss_individual: false
    ))

    assert_equal money("90.00"), line(charge, "iss")
    assert_equal money("3225.60"), charge.patient_pays
    assert_match "Adamantina", charge.legal_basis
  end

  test "municipio sem aliquota publicada so entra quando a pessoa informa o percentual" do
    charge = Tax::ChecklistCharge.call(checklist: checklist(
      place_code: "3548500",
      iss_rate: "0.04",
      amount: "150",
      quantity: 20,
      iss_current: true,
      inss_individual: false
    ))

    assert_equal money("120.00"), line(charge, "iss")
    assert_match "Santos", charge.place_name
  end

  test "outro municipio usa a aliquota informada entre 2 e 5" do
    charge = Tax::ChecklistCharge.call(checklist: checklist(
      place_code: "outro",
      iss_rate: "0.035",
      amount: "150",
      quantity: 20,
      iss_current: true,
      inss_individual: false
    ))

    assert_equal money("105.00"), line(charge, "iss")
  end

  test "sessao isolada abaixo do minimo usa a base minima do inss" do
    charge = Tax::ChecklistCharge.call(checklist: checklist(
      place_code: "brasilia",
      amount: "150",
      quantity: 1,
      inss_individual: true,
      iss_current: false
    ))

    assert_equal money("324.20"), line(charge, "inss")
    assert_match "salário mínimo", charge.notes.join(" ")
  end

  private
    def checklist(attrs)
      Checklist.new({
        receita_saude: true,
        carne_leao: false,
        income_tax_filed: false,
        iss_current: false,
        inss_individual: false,
        quantity: 1
      }.merge(attrs))
    end

    def line(charge, key)
      charge.lines.find { |item| item.key == key }.amount
    end

    def money(value)
      BigDecimal(value)
    end
end
