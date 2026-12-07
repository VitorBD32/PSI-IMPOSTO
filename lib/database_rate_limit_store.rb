# Store compartilhada em PostgreSQL para rate limiting entre instâncias e workers.
# Implementa a interface mínima usada por ActionController::RateLimiting (`increment` e `clear`).
class DatabaseRateLimitStore
  def increment(name, amount = 1, expires_in: 1.minute, **_options)
    now = Time.current
    expires_at = now + expires_in
    key = normalize_key(name)

    sql = ActiveRecord::Base.sanitize_sql_array([
      <<~SQL,
        INSERT INTO rate_limit_entries (key, count, expires_at)
        VALUES (?, ?, ?)
        ON CONFLICT (key) DO UPDATE
        SET
          count = CASE
            WHEN rate_limit_entries.expires_at <= ? THEN ?
            ELSE rate_limit_entries.count + ?
          END,
          expires_at = CASE
            WHEN rate_limit_entries.expires_at <= ? THEN ?
            ELSE rate_limit_entries.expires_at
          END
        RETURNING count
      SQL
      key, amount, expires_at,
      now, amount, amount,
      now, expires_at
    ])

    result = ActiveRecord::Base.connection.select_value(sql).to_i
    prune_expired(now) if rand(100) == 0
    result
  end

  def clear
    ActiveRecord::Base.connection.execute("DELETE FROM rate_limit_entries")
  end

  private
    def normalize_key(name)
      raw = name.to_s
      raw.bytesize <= 255 ? raw : "sha256:#{Digest::SHA256.hexdigest(raw)}"
    end

    def prune_expired(now)
      sql = ActiveRecord::Base.sanitize_sql_array([
        "DELETE FROM rate_limit_entries WHERE expires_at <= ?",
        now
      ])
      ActiveRecord::Base.connection.execute(sql)
    end
end
