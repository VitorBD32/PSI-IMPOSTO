class Municipality < ApplicationRecord
  self.primary_key = "ibge_code"

  def self.search(term, limit: 12)
    tokens = I18n.transliterate(term.to_s).downcase.scan(/[a-z0-9]+/)
    return none if tokens.empty?

    query = tokens.map { |token| "#{token}:*" }.join(" & ")
    quoted = connection.quote(query)
    where("search_vector @@ to_tsquery('simple', #{quoted})")
      .order(Arel.sql("ts_rank(search_vector, to_tsquery('simple', #{quoted})) DESC, char_length(search_name) ASC, name ASC"))
      .limit(limit)
  end

  def self.search_name_for(name)
    I18n.transliterate(name.to_s).downcase.gsub(/[^a-z0-9]+/, " ").squeeze(" ").strip
  end

  def label
    "#{name} — #{state}"
  end

  def to_place
    catalog = Tax::Places.catalog_for(ibge_code)
    if catalog && (iss_rate.nil? || catalog.iss_rate == iss_rate.to_d)
      return catalog.with(code: ibge_code)
    end

    Tax::Places::Place.new(
      code: ibge_code,
      city: name,
      state: state,
      iss_rate: iss_rate&.to_d,
      legal_basis: legal_basis,
      custom: false,
      ibge: ibge_code
    )
  end

  def legal_basis
    if iss_rate.nil?
      "O extrato de alíquotas da NFS-e de 03/09/2026 não traz o item 04.16.01 para este município. Informe a alíquota da lei local, entre 2% e 5%."
    else
      "Painel nacional da NFS-e, extrato de 03/09/2026, código 04.16.01 (psicologia) em #{name} — #{state}, alíquota de #{self.class.percent_text(iss_rate)}% com vigência em #{I18n.l(iss_effective_on, format: :short)}."
    end
  end

  def self.percent_text(rate)
    text = (rate.to_d * 100).to_s("F")
    text.sub(/\.0+\z/, "").sub(/(\.\d*?)0+\z/, "\\1").tr(".", ",")
  end
end
