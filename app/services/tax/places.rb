module Tax
  module Places
    Place = Data.define(:code, :city, :state, :iss_rate, :legal_basis, :custom) do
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
      custom: true
    )

    def self.place(code, city, state, rate, legal_basis)
      Place.new(code:, city:, state:, iss_rate: BigDecimal(rate), legal_basis:, custom: false)
    end

    # Alíquotas do item 4.16 (psicologia). Onde o painel nacional da NFS-e
    # informa o item, a citação usa essa vigência. Nas demais capitais, a
    # alíquota é a divulgada para serviços de saúde em 2026 e precisa ser
    # conferida na lei municipal.
    CATALOG = [
      place("aracaju", "Aracaju", "SE", "0.05", "Painel nacional da NFS-e, item 4.16, vigência informada em 20/10/2023."),
      place("belem", "Belém", "PA", "0.05", "Alíquota de 5% divulgada para serviços de saúde. Confira o item 4.16 na lei do ISS de Belém."),
      place("belo-horizonte", "Belo Horizonte", "MG", "0.05", "Alíquota de 5% divulgada para serviços de saúde. Confira o item 4.16 na lei do ISS de Belo Horizonte."),
      place("boa-vista", "Boa Vista", "RR", "0.05", "Painel nacional da NFS-e, item 4.16, vigência informada em 04/12/2025."),
      place("brasilia", "Brasília", "DF", "0.02", "Decreto nº 25.508, art. 38, Anexo I, item 04.16 (psicologia), alíquota de 2%."),
      place("campinas", "Campinas", "SP", "0.02", "Alíquota de 2% divulgada para serviços de saúde. Confira o item 4.16 na lei do ISS de Campinas."),
      place("campo-grande", "Campo Grande", "MS", "0.02", "Alíquota de 2% divulgada para serviços de saúde. Confira o item 4.16 na lei do ISS de Campo Grande."),
      place("cuiaba", "Cuiabá", "MT", "0.05", "Painel nacional da NFS-e, item 4.16, vigência informada em 01/11/2023."),
      place("curitiba", "Curitiba", "PR", "0.05", "Cadastro da prefeitura no Sistema Nacional da NFS-e, item 4.16, alíquota de 5%, vigência informada em 30/08/2023."),
      place("florianopolis", "Florianópolis", "SC", "0.02", "Painel nacional da NFS-e, item 4.16, vigência informada em 27/08/2025."),
      place("fortaleza", "Fortaleza", "CE", "0.05", "Alíquota de 5% divulgada para serviços de saúde. Confira o item 4.16 na lei do ISS de Fortaleza."),
      place("goiania", "Goiânia", "GO", "0.05", "Painel nacional da NFS-e, item 4.16, vigência informada em 31/12/2025."),
      place("joao-pessoa", "João Pessoa", "PB", "0.05", "Alíquota de 5% divulgada para serviços de saúde. Confira o item 4.16 na lei do ISS de João Pessoa."),
      place("macapa", "Macapá", "AP", "0.05", "Painel nacional da NFS-e, item 4.16, vigência informada em 30/11/2025."),
      place("maceio", "Maceió", "AL", "0.05", "Alíquota de 5% divulgada para serviços de saúde. Confira o item 4.16 na lei do ISS de Maceió."),
      place("manaus", "Manaus", "AM", "0.03", "Alíquota de 3% divulgada para serviços de saúde. Confira o item 4.16 na lei do ISS de Manaus."),
      place("natal", "Natal", "RN", "0.05", "Painel nacional da NFS-e, item 4.16, vigência informada em 01/01/2026."),
      place("palmas", "Palmas", "TO", "0.05", "Painel nacional da NFS-e, item 4.16, vigência informada em 02/10/2023."),
      place("porto-alegre", "Porto Alegre", "RS", "0.02", "Painel nacional da NFS-e, item 4.16, vigência informada em 17/04/2023."),
      place("porto-velho", "Porto Velho", "RO", "0.05", "Painel nacional da NFS-e, item 4.16, vigência informada em 09/10/2025."),
      place("recife", "Recife", "PE", "0.05", "Alíquota de 5% divulgada para serviços de saúde. Confira o item 4.16 na lei do ISS de Recife."),
      place("rio-branco", "Rio Branco", "AC", "0.03", "Painel nacional da NFS-e, item 4.16, vigência informada em 30/12/2022."),
      place("rio-de-janeiro", "Rio de Janeiro", "RJ", "0.05", "Alíquota de 5% divulgada para serviços de saúde. Confira o item 4.16 na lei do ISS do Rio de Janeiro."),
      place("salvador", "Salvador", "BA", "0.05", "Painel nacional da NFS-e, item 4.16, vigência informada em 10/12/2025."),
      place("sao-luis", "São Luís", "MA", "0.05", "Painel nacional da NFS-e, item 4.16, vigência informada em 17/12/2025."),
      place("sao-paulo", "São Paulo", "SP", "0.02", "Cadastro da Prefeitura de São Paulo no Sistema Nacional da NFS-e, item 4.16 (códigos 04.16.01), alíquota de 2%, vigência informada em 22/12/2025."),
      place("teresina", "Teresina", "PI", "0.03", "Alíquota de 3% divulgada para serviços de saúde. Confira o item 4.16 na lei do ISS de Teresina."),
      place("vitoria", "Vitória", "ES", "0.05", "Painel nacional da NFS-e, item 4.16, vigência informada em 11/11/2025.")
    ].freeze

    BY_CODE = (CATALOG + [ CUSTOM ]).index_by(&:code).freeze

    module_function

    def all
      CATALOG
    end

    def codes
      BY_CODE.keys
    end

    def find(code)
      BY_CODE[code.to_s]
    end
  end
end
