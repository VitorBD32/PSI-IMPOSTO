require "csv"

module Tax
  class MunicipalityCatalog
    PATH = Rails.root.join("db/data/municipios.csv")

    def self.load!
      now = Time.current
      rows = CSV.read(PATH, headers: true).map do |row|
        {
          ibge_code: row["ibge_code"],
          name: row["name"],
          state: row["state"],
          search_name: Municipality.search_name_for(row["name"]),
          iss_rate: decimal_rate(row["iss_rate"]),
          iss_effective_on: row["iss_effective_on"].presence,
          created_at: now,
          updated_at: now
        }
      end

      Municipality.upsert_all(rows, unique_by: :ibge_code)
      rows.size
    end

    def self.decimal_rate(value)
      text = value.to_s.strip.tr(",", ".")
      return if text.empty?

      rate = BigDecimal(text)
      rate > BigDecimal("0.05") ? rate / 100 : rate
    end
  end
end
