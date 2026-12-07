# Em produção, garante que a aplicação só inicie com PostgreSQL persistente
# (banco padrão `psi_imposto`) e SECRET_KEY_BASE fixa, proibindo SQLite.
if Rails.env.production?
  asset_precompile = ENV["RAILS_ASSETS_PRECOMPILE"] == "1" ||
    ENV["SECRET_KEY_BASE_DUMMY"].present? ||
    (defined?(Rake) && Rake.respond_to?(:application) &&
      Rake.application.top_level_tasks.any? { |task| task.start_with?("assets:") })

  unless asset_precompile
    database_url = ENV["DATABASE_URL"].presence || ENV["POSTGRES_URL"].presence
    if database_url.present? && !database_url.match?(/\Apostgres(?:ql)?:\/\//)
      raise "Configuração inválida em produção: DATABASE_URL/POSTGRES_URL deve apontar para PostgreSQL (nunca SQLite)."
    end

    if ENV["SECRET_KEY_BASE"].blank? || ENV["SECRET_KEY_BASE"] == "assets"
      raise "Configuração inválida em produção: defina SECRET_KEY_BASE para preservar sessões e cookies entre reinícios."
    end

    Rails.application.config.after_initialize do
      db_config = ActiveRecord::Base.connection_db_config
      unless db_config.adapter == "postgresql"
        raise "Configuração inválida em produção: adaptador '#{db_config.adapter}' não permitido; use PostgreSQL."
      end

      if db_config.database.blank?
        raise "Configuração inválida em produção: nenhum banco PostgreSQL configurado (esperado psi_imposto)."
      end

      if defined?(Rails::Server)
        migration_context = ActiveRecord::Base.connection_pool.migration_context
        accounts = Production::AccountGuard.snapshot
        if migration_context.needs_migration?
          migration_context.migrate
          Rails.application.load_seed
        elsif !TaxPremise.exists?
          Rails.application.load_seed
        elsif Municipality.none?
          Tax::MunicipalityCatalog.load!
        end
        Production::AccountGuard.verify!(accounts)
      end
    end
  end
end
