require "test_helper"

class SimulationsFlowTest < ActionDispatch::IntegrationTest
  test "calcular uma sessao com repasse salva e exibe o resultado" do
    sign_in

    assert_difference -> { Simulation.count }, 1 do
      post simulations_path, params: {
        simulation: {
          amount: "150,00",
          quantity: 1,
          period: "session",
          pass_through: true,
          tax_premise_id: tax_premises(:regular_2027).id
        }
      }
    end

    follow_redirect!
    assert_response :success
    assert_match "R$ 6,78", response.body
    assert_match "R$ 156,78", response.body
    assert_match "R$ 143,51", response.body
  end

  test "valor invalido volta para o formulario com o erro" do
    sign_in

    assert_no_difference -> { Simulation.count } do
      post simulations_path, params: {
        simulation: {
          amount: "0",
          quantity: 1,
          period: "month",
          pass_through: false,
          tax_premise_id: tax_premises(:regular_2027).id
        }
      }
    end

    assert_response :unprocessable_entity
    assert_match "precisa ser maior que zero", response.body
  end

  test "apaga um calculo salvo" do
    sign_in
    simulation = Simulation.create!(
      user: users(:ana),
      tax_premise: tax_premises(:regular_2027),
      amount: "3000",
      period: "month",
      pass_through: true
    )

    assert_difference -> { Simulation.count }, -1 do
      delete simulation_path(simulation)
    end

    assert_redirected_to simulations_path
  end

  test "paginas de apoio respondem" do
    get premises_path
    assert_response :success
    assert_match "não é abrir empresa", response.body

    get timeline_path
    assert_response :success
    assert_match "1º de janeiro de 2027", response.body
  end
end
