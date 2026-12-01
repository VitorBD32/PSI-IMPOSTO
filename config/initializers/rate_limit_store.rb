# Contagem por processo. O teste usa o mesmo objeto e zera a cada exemplo.
RATE_LIMIT_STORE = ActiveSupport::Cache::MemoryStore.new
