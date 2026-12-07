require "test_helper"

class Production::AccountGuardTest < ActiveSupport::TestCase
  test "o seed de municipios nao apaga conta nem senha" do
    before = Production::AccountGuard.snapshot
    email = users(:ana).email
    digest = users(:ana).password_digest

    Tax::MunicipalityCatalog.load!
    Production::AccountGuard.verify!(before)

    ana = User.find_by!(email: email)
    assert_equal digest, ana.password_digest
    assert_equal users(:ana).id, ana.id
  end

  test "recusa iniciar se uma conta cadastrada sumir" do
    before = Production::AccountGuard.snapshot
    users(:ana).delete

    error = assert_raises(Production::AccountGuard::AccountsLost) do
      Production::AccountGuard.verify!(before)
    end
    assert_match "users", error.message
  end
end
