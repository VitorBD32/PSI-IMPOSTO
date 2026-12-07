require "test_helper"

class ChecklistsFlowTest < ActionDispatch::IntegrationTest
  test "checklist incompleto explica os itens em aberto" do
    sign_in
    post checklists_path, params: {
      checklist: {
        receita_saude: false,
        carne_leao: true,
        income_tax_filed: true,
        iss_current: true,
        inss_individual: true,
        place_code: "sao-paulo",
        amount: "150",
        quantity: 20
      }
    }

    follow_redirect!
    assert_response :success
    assert_match "1 ponto para acertar", response.body
    assert_match "Receita Saúde", response.body
    assert_match "R$ 3.795,60", response.body
    assert_match "São Paulo", response.body
  end

  test "checklist sem resposta devolve o formulario" do
    sign_in
    post checklists_path, params: { checklist: { receita_saude: true } }

    assert_response :unprocessable_entity
    assert_match "escolha sim ou não", response.body
  end
end
