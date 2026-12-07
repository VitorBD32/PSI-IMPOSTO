module Production
  class AccountGuard
    class AccountsLost < StandardError; end

    def self.snapshot
      {
        "users" => user_rows,
        "simulations" => owned_rows(Simulation),
        "checklists" => owned_rows(Checklist),
        "feedbacks" => owned_rows(Feedback)
      }
    end

    def self.verify!(before)
      current = snapshot
      before.each do |table, rows|
        next if rows.nil?

        missing = rows - current.fetch(table, [])
        next if missing.empty?

        raise AccountsLost, "O deploy não iniciou: #{missing.size} registro(s) de #{table} deixariam de existir. As contas, senhas e vínculos com o Google permanecem no PostgreSQL."
      end
    end

    def self.user_rows
      return nil unless User.table_exists?

      User.order(:id).pluck(:id, :email, :password_digest, :google_uid, :provider, :session_token)
    end

    def self.owned_rows(model)
      return nil unless model.table_exists?

      model.order(:id).pluck(:id, :user_id)
    end
  end
end
