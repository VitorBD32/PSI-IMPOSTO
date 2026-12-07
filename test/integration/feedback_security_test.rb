require "test_helper"

class FeedbackSecurityTest < ActionDispatch::IntegrationTest
  test "visitante nao envia comentario" do
    assert_no_difference -> { Feedback.count } do
      post feedbacks_path, params: { feedback: { message: "Quero uma melhoria util" } }
    end
    assert_redirected_to login_path
  end

  test "comentario de uma conta nao aparece para outra" do
    sign_in users(:bia)
    post feedbacks_path, params: { feedback: { message: "Segredo da Bia sobre o calculo" } }
    assert_redirected_to root_path

    sign_in
    get root_path
    assert_response :success
    assert_no_match "Segredo da Bia", response.body
  end

  test "comentario ignora conta forjada e remove marcacao executavel" do
    sign_in
    payload = "<script>alert(1)</script><img src=x onerror=alert(1)> javascript:alert(1)"

    assert_difference -> { Feedback.count }, 1 do
      post feedbacks_path, params: {
        feedback: {
          message: payload,
          user_id: users(:bia).id
        }
      }
    end

    feedback = Feedback.order(:id).last
    assert_equal users(:ana).id, feedback.user_id
    assert_no_match(/<script/i, feedback.message)
    assert_no_match(/onerror/i, feedback.message)
    assert_no_match(/javascript:/i, feedback.message)

    get root_path
    assert_no_match "<script>alert(1)</script>", response.body
    assert_no_match "onerror=", response.body
  end

  test "exportacao traz so o comentario da propria conta" do
    users(:bia).feedbacks.create!(message: "Comentario privado da Bia")
    users(:ana).feedbacks.create!(message: "Minha sugestao de tela")
    sign_in

    get account_export_path
    assert_match "Minha sugestao de tela", response.body
    assert_no_match "Comentario privado da Bia", response.body
    assert_no_match "<script", response.body
  end

  test "apagar a conta apaga os comentarios" do
    sign_in
    users(:ana).feedbacks.create!(message: "Comentario que deve sumir")

    delete account_path, params: { confirmation: "APAGAR" }

    assert_equal 0, Feedback.where(user_id: users(:ana).id).count
  end

  test "muitos comentarios seguidos sao bloqueados" do
    sign_in

    8.times do |index|
      post feedbacks_path, params: { feedback: { message: "Sugestao numero #{index} agora" } }
      assert_response :redirect
    end

    assert_no_difference -> { Feedback.count } do
      post feedbacks_path, params: { feedback: { message: "Esta sugestao passa do limite" } }
    end
    follow_redirect!
    assert_match "Muitos comentários", response.body
  end

  test "usuario comum nao acessa listagem de feedbacks" do
    sign_in users(:ana)

    get feedbacks_path
    assert_redirected_to root_path
    follow_redirect!
    assert_match "Acesso restrito ao administrador", response.body
  end

  test "administrador vitordebrito23@gmail.com visualiza feedbacks de todos os usuarios" do
    users(:ana).feedbacks.create!(message: "Sugestao da Ana para comparacao")
    users(:bia).feedbacks.create!(message: "Sugestao da Bia sobre relatorio")

    sign_in users(:admin)
    get feedbacks_path
    assert_response :success
    assert_match "Sugestao da Ana para comparacao", response.body
    assert_match "Sugestao da Bia sobre relatorio", response.body
    assert_match "vitordebrito23@gmail.com", response.body
  end

  test "cadastro comum nao concede privilegio de administrador mesmo tentando forjar admin" do
    post signup_path, params: {
      user: {
        name: "Atacante",
        email: "atacante-admin@example.com",
        password: "senha-muito-segura-123",
        password_confirmation: "senha-muito-segura-123",
        adult: "1",
        accepted_privacy: "1",
        admin: true
      }
    }

    user = User.find_by!(email: "atacante-admin@example.com")
    assert_not user.admin?

    get feedbacks_path
    assert_redirected_to root_path
  end
end
