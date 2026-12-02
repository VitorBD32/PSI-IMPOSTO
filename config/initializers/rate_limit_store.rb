require_relative "../../lib/database_rate_limit_store"

# Usa contadores compartilhados no PostgreSQL em produção/desenvolvimento
# (resiste a múltiplas instâncias, workers e reinícios). Em teste, usa memória.
RATE_LIMIT_STORE =
  if Rails.env.test?
    ActiveSupport::Cache::MemoryStore.new
  else
    DatabaseRateLimitStore.new
  end
