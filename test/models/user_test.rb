require "test_helper"

class UserTest < ActiveSupport::TestCase
  test "grava senha apenas como hash e autentica" do
    user = User.create!(
      name: "Carla Dias",
      email: "Carla@Example.com",
      password: "senha-segura-12",
      password_confirmation: "senha-segura-12",
      provider: "password",
      consent_at: Time.current,
      consent_version: User::CONSENT_VERSION,
      adult: "1"
    )

    stored = User.find(user.id)
    assert_equal "carla@example.com", stored.email
    assert_nil stored.password
    assert stored.authenticate("senha-segura-12")
    assert_not_equal "senha-segura-12", stored.password_digest
  end

  test "recusa senha curta e cadastro sem consentimento" do
    user = User.new(
      name: "Carla",
      email: "carla@example.com",
      password: "curta",
      password_confirmation: "curta",
      provider: "password"
    )

    assert_not user.valid?
    assert_includes user.errors[:password], "precisa ter pelo menos 12 caracteres"
    assert_includes user.errors[:consent_version], "precisa ser aceita"
    assert_includes user.errors[:base], "A conta é só para maiores de 18 anos."
  end

  test "nao revela se o e-mail existe" do
    assert_nil User.authenticate_by_password("nao-existe@example.com", "senha-segura-12")
    assert_nil User.authenticate_by_password(users(:ana).email, "senha-errada-12")
    assert_equal users(:ana), User.authenticate_by_password(" Ana@Example.com ", "senha-segura-12")
  end

  test "exportacao nao inclui segredo" do
    data = users(:ana).personal_data

    assert_equal "ana@example.com", data[:email]
    assert_not data.key?(:password_digest)
    assert_not data.key?(:session_token)
    assert_not data.key?(:google_uid)
  end
end
