module Tax
  module Places
    Place = Data.define(:code, :city, :state, :iss_rate, :legal_basis, :custom, :ibge) do
      def label
        custom ? "Outro município" : "#{city} — #{state}"
      end
    end

    BASE_RULE = "Base de cálculo: preço do serviço de psicologia, item 4.16 da LC 116/2003. O ISS é devido no município do estabelecimento do prestador (art. 3º). A alíquota é a da lei local e fica entre 2% e 5%.".freeze

    CUSTOM = Place.new(
      code: "outro",
      city: "Outro município",
      state: "",
      iss_rate: nil,
      legal_basis: "Informe a alíquota do item 4.16 na lei do ISS do seu município. A LC 116/2003 não permite menos de 2% nem mais de 5%.",
      custom: true,
      ibge: nil
    )

    def self.place(code, city, state, rate, legal_basis, ibge)
      Place.new(code:, city:, state:, iss_rate: BigDecimal(rate), legal_basis:, custom: false, ibge:)
    end

    # Alíquotas do item 4.16 (psicologia). Onde o painel nacional da NFS-e
    # informa o item, a citação usa essa vigência. Nas demais capitais, a
    # alíquota é a divulgada para serviços de saúde e precisa ser conferida
    # na lei municipal. O código do IBGE liga a capital à busca por nome.
    CATALOG = [
      place("aracaju", "Aracaju", "SE", "0.05", "Painel nacional da NFS-e, item 4.16, vigência informada em 20/10/2023.", "2800308"),
      place("belem", "Belém", "PA", "0.05", "Alíquota de 5% divulgada para serviços de saúde. Confira o item 4.16 na lei do ISS de Belém.", "1501402"),
      place("belo-horizonte", "Belo Horizonte", "MG", "0.05", "Alíquota de 5% divulgada para serviços de saúde. Confira o item 4.16 na lei do ISS de Belo Horizonte.", "3106200"),
      place("boa-vista", "Boa Vista", "RR", "0.05", "Painel nacional da NFS-e, item 4.16, vigência informada em 04/12/2025.", "1400100"),
      place("brasilia", "Brasília", "DF", "0.02", "Decreto nº 25.508, art. 38, Anexo I, item 04.16 (psicologia), alíquota de 2%.", "5300108"),
      place("campinas", "Campinas", "SP", "0.02", "Alíquota de 2% divulgada para serviços de saúde. Confira o item 4.16 na lei do ISS de Campinas.", "3509502"),
      place("campo-grande", "Campo Grande", "MS", "0.02", "Alíquota de 2% divulgada para serviços de saúde. Confira o item 4.16 na lei do ISS de Campo Grande.", "5002704"),
      place("cuiaba", "Cuiabá", "MT", "0.05", "Painel nacional da NFS-e, item 4.16, vigência informada em 01/11/2023.", "5103403"),
      place("curitiba", "Curitiba", "PR", "0.05", "Cadastro da prefeitura no Sistema Nacional da NFS-e, item 4.16, alíquota de 5%, vigência informada em 30/08/2023.", "4106902"),
      place("florianopolis", "Florianópolis", "SC", "0.02", "Painel nacional da NFS-e, item 4.16, vigência informada em 27/08/2025.", "4205407"),
      place("fortaleza", "Fortaleza", "CE", "0.05", "Alíquota de 5% divulgada para serviços de saúde. Confira o item 4.16 na lei do ISS de Fortaleza.", "2304400"),
      place("goiania", "Goiânia", "GO", "0.05", "Painel nacional da NFS-e, item 4.16, vigência informada em 31/12/2025.", "5208707"),
      place("joao-pessoa", "João Pessoa", "PB", "0.05", "Alíquota de 5% divulgada para serviços de saúde. Confira o item 4.16 na lei do ISS de João Pessoa.", "2507507"),
      place("macapa", "Macapá", "AP", "0.05", "Painel nacional da NFS-e, item 4.16, vigência informada em 30/11/2025.", "1600303"),
      place("maceio", "Maceió", "AL", "0.05", "Alíquota de 5% divulgada para serviços de saúde. Confira o item 4.16 na lei do ISS de Maceió.", "2704302"),
      place("manaus", "Manaus", "AM", "0.03", "Alíquota de 3% divulgada para serviços de saúde. Confira o item 4.16 na lei do ISS de Manaus.", "1302603"),
      place("natal", "Natal", "RN", "0.05", "Painel nacional da NFS-e, item 4.16, vigência informada em 01/01/2026.", "2408102"),
      place("palmas", "Palmas", "TO", "0.05", "Painel nacional da NFS-e, item 4.16, vigência informada em 02/10/2023.", "1721000"),
      place("porto-alegre", "Porto Alegre", "RS", "0.02", "Painel nacional da NFS-e, item 4.16, vigência informada em 17/04/2023.", "4314902"),
      place("porto-velho", "Porto Velho", "RO", "0.05", "Painel nacional da NFS-e, item 4.16, vigência informada em 09/10/2025.", "1100205"),
      place("recife", "Recife", "PE", "0.05", "Alíquota de 5% divulgada para serviços de saúde. Confira o item 4.16 na lei do ISS de Recife.", "2611606"),
      place("rio-branco", "Rio Branco", "AC", "0.03", "Painel nacional da NFS-e, item 4.16, vigência informada em 30/12/2022.", "1200401"),
      place("rio-de-janeiro", "Rio de Janeiro", "RJ", "0.05", "Alíquota de 5% divulgada para serviços de saúde. Confira o item 4.16 na lei do ISS do Rio de Janeiro.", "3304557"),
      place("salvador", "Salvador", "BA", "0.05", "Painel nacional da NFS-e, item 4.16, vigência informada em 10/12/2025.", "2927408"),
      place("sao-luis", "São Luís", "MA", "0.05", "Painel nacional da NFS-e, item 4.16, vigência informada em 17/12/2025.", "2111300"),
      place("sao-paulo", "São Paulo", "SP", "0.02", "Cadastro da Prefeitura de São Paulo no Sistema Nacional da NFS-e, item 4.16 (códigos 04.16.01), alíquota de 2%, vigência informada em 22/12/2025.", "3550308"),
      place("teresina", "Teresina", "PI", "0.03", "Alíquota de 3% divulgada para serviços de saúde. Confira o item 4.16 na lei do ISS de Teresina.", "2211001"),
      place("vitoria", "Vitória", "ES", "0.05", "Painel nacional da NFS-e, item 4.16, vigência informada em 11/11/2025.", "3205309")
    ].freeze

    BY_CODE = (CATALOG + [ CUSTOM ]).index_by(&:code).freeze
    BY_IBGE = CATALOG.index_by(&:ibge).freeze

    module_function

    def all
      CATALOG
    end

    def codes
      BY_CODE.keys
    end

    def catalog_for(ibge)
      BY_IBGE[ibge.to_s]
    end

    def find(code)
      text = code.to_s
      return BY_CODE[text] if BY_CODE.key?(text)

      Municipality.find_by(ibge_code: text)&.to_place
    end
  end
end
