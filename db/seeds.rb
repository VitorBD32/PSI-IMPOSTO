premises = [
  {
    year: 2027,
    name: "2027 — cobrança no regime regular",
    cbs_gross: "0.112",
    ibs_gross: "0.001",
    reduction_factor: "0.4",
    applies_reduction: true,
    informative_only: false,
    nano_annual_limit: "40500.00",
    featured: true,
    summary: "Pessoa física no regime regular, com a redução de 60% dos serviços de psicologia. A CBS de referência usada na cartilha é 11,3%, menos 0,1 ponto percentual, vezes 40%. O IBS de teste é 0,1% vezes 40%. A conta não abate créditos de despesa.",
    legal_basis: "EC 132/2023, LC 214/2025 (art. 130 e Anexo III) e LC 227/2026. Premissas conferidas até 12/11/2026; o percentual da CBS ainda dependia de definição do Senado."
  },
  {
    year: 2026,
    name: "2026 — alíquotas só informativas",
    cbs_gross: "0.009",
    ibs_gross: "0.001",
    reduction_factor: "1.0",
    applies_reduction: false,
    informative_only: true,
    nano_annual_limit: "40500.00",
    featured: false,
    summary: "Em 2026 a CBS de 0,9% e o IBS de 0,1% aparecem para teste. Para quem cumpre as obrigações, a cartilha registra que não há pagamento nesse ano. A redução de 60% não foi aplicada neste cenário.",
    legal_basis: "Cronograma descrito na cartilha, com informações conferidas até 12/11/2026."
  }
]

premises.each do |attrs|
  TaxPremise.find_or_initialize_by(year: attrs[:year]).update!(attrs)
end

# Só premissas e municípios. Contas, simulações, checklists e comentários
# ficam como estão para quem já se cadastrou continuar entrando.
loaded = Tax::MunicipalityCatalog.load!
puts "#{loaded} municípios carregados para a busca do ISS."
