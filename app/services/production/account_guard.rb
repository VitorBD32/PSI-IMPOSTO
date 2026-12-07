module Production
  class AccountGuard
    class AccountsLost < StandardError; end

    TABLES = {
      "users" => %w[id email password_digest google_uid provider session_token],
      "simulations" => %w[id user_id],
      "checklists" => %w[id user_id],
      "feedbacks" => %w[id user_id]
    }.freeze

    def self.snapshot
      TABLES.to_h { |table, columns| [ table, identity_rows(table, columns) ] }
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

    def self.identity_rows(table, columns)
      connection = ActiveRecord::Base.connection
      return nil unless connection.data_source_exists?(table)

      selected = columns & connection.columns(table).map(&:name)
      return [] if selected.empty?

      quoted_table = connection.quote_table_name(table)
      quoted_columns = selected.map { |column| connection.quote_column_name(column) }.join(", ")
      order = connection.quote_column_name("id")
      connection.select_rows("SELECT #{quoted_columns} FROM #{quoted_table} ORDER BY #{order}")
    end
  end
end
