require "test_helper"

class ChecklistTest < ActiveSupport::TestCase
  test "lista somente as respostas negativas" do
    checklist = Checklist.create!(
      receita_saude: true,
      carne_leao: false,
      income_tax_filed: true,
      iss_current: false,
      inss_individual: true,
      place_code: "sao-paulo",
      amount: "150",
      quantity: 8
    )

    assert_equal [ :carne_leao, :iss_current ], checklist.pending_questions.keys
    assert_not checklist.ready?
  end

  test "exige sim ou nao em cada pergunta" do
    checklist = Checklist.new(receita_saude: true)

    assert_not checklist.valid?
    assert_includes checklist.errors[:carne_leao], "escolha sim ou não"
  end
end
