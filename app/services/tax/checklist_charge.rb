module Tax
  class ChecklistCharge
    Line = Data.define(:key, :label, :amount, :detail, :included, :note)

    Result = Data.define(
      :ok, :message, :place_name, :legal_basis, :base_rule,
      :session_amount, :quantity, :base_amount,
      :patient_pays, :per_session, :keeps, :added_total,
      :lines, :notes
    )

    MINIMUM_WAGE = BigDecimal("1621.00")
    CONTRIBUTION_CEILING = BigDecimal("8475.55")
    INSS_RATE = BigDecimal("0.20")
    SIMPLIFIED_DEDUCTION = BigDecimal("607.20")
    IR_ZERO_UNTIL = BigDecimal("5000")
    IR_REDUCTION_UNTIL = BigDecimal("7350")
    IR_REDUCTION_OFFSET = BigDecimal("978.62")
    IR_REDUCTION_FACTOR = BigDecimal("0.133145")

    BRACKETS = [
      { up_to: BigDecimal("2428.80"), rate: BigDecimal("0"), deduction: BigDecimal("0") },
      { up_to: BigDecimal("2826.65"), rate: BigDecimal("0.075"), deduction: BigDecimal("182.16") },
      { up_to: BigDecimal("3751.05"), rate: BigDecimal("0.15"), deduction: BigDecimal("394.16") },
      { up_to: BigDecimal("4664.68"), rate: BigDecimal("0.225"), deduction: BigDecimal("675.49") },
      { up_to: nil, rate: BigDecimal("0.275"), deduction: BigDecimal("908.73") }
    ].freeze

    def self.call(...)
      new(...).call
    end

    def initialize(checklist:, premise: TaxPremise.current)
      @checklist = checklist
      @premise = premise
      @session_amount = decimal(checklist.amount)
      @quantity = checklist.quantity.to_i
    end

    def call
      return failure("Informe um preço maior que zero.") unless @session_amount.positive?
      return failure("Informe ao menos uma sessão no mês.") unless @quantity.positive?
      return failure("Carregue as premissas de 2027 para somar CBS e IBS.") unless @premise

      base = money(@session_amount * @quantity)
      place = Tax::Places.find(@checklist.place_code)
      consumption = Tax::Calculator.call(
        premise: @premise,
        amount: @session_amount,
        quantity: @quantity,
        period: "session",
        pass_through: true
      )

      lines = []
      notes = [
        "CBS e IBS seguem a simulação de #{@premise.year}, com a redução de 60% quando a regra aplica. O município muda o ISS, não essas duas alíquotas.",
        "Carnê-leão e declaração anual são o mesmo imposto de renda. A conta soma esse tributo uma vez só.",
        "Isto compara o preço da cobrança. Não é um parecer do seu caso."
      ]

      lines << line("cbs", "CBS", consumption.cbs_amount, "#{percent(consumption.cbs_rate)} sobre o preço", true, nil)
      lines << line("ibs", "IBS", consumption.ibs_amount, "#{percent(consumption.ibs_rate)} sobre o preço", true, nil)
      lines.concat(legacy_lines(base, place, notes))

      added = lines.sum(money(0), &:amount)
      patient = base + added

      Result.new(
        ok: true,
        message: nil,
        place_name: place&.label,
        legal_basis: legal_basis_for(place),
        base_rule: Tax::Places::BASE_RULE,
        session_amount: @session_amount,
        quantity: @quantity,
        base_amount: base,
        patient_pays: patient,
        per_session: money(patient / @quantity),
        keeps: base,
        added_total: added,
        lines: lines,
        notes: notes
      )
    end

    private
      def legacy_lines(base, place, notes)
        iss_amount, iss_detail, iss_note = iss_parts(base, place)
        inss_amount, inss_note, inss_notes = inss_parts(base)
        carne = @checklist.carne_leao == true
        declaration = @checklist.income_tax_filed == true
        iss_on = @checklist.iss_current == true
        inss_on = @checklist.inss_individual == true
        notes.concat(inss_notes) if inss_on
        ir_amount = income_tax(base, inss_on ? inss_amount : money(0))

        [
          line("receita_saude", "Receita Saúde", money(0), "sem alíquota", @checklist.receita_saude == true, "O recibo não acrescenta tributo ao preço."),
          line("carne_leao", "Carnê-leão", carne ? ir_amount : money(0), "tabela mensal de 2026", carne, carne ? "Imposto de renda do mês, já com a redução da Lei nº 15.270/2025." : "Fora da cobrança."),
          line("income_tax_filed", "Declaração de imposto de renda", declaration && !carne ? ir_amount : money(0), "mesmo imposto do carnê-leão", declaration, declaration && carne ? "O valor já entrou no carnê-leão e não soma de novo." : "A declaração anual acerta o mesmo imposto; não é um segundo tributo."),
          line("iss", "ISS", iss_on ? iss_amount : money(0), iss_detail, iss_on, iss_note),
          line("inss", "INSS", inss_on ? inss_amount : money(0), "20% do contribuinte individual", inss_on, inss_note)
        ]
      end

      def iss_parts(base, place)
        return [ money(0), "escolha o município", "Sem o município, o ISS fica de fora." ] unless place

        if place.iss_rate.nil?
          rate = @checklist.iss_rate
          city = place.custom ? "outro município" : place.city
          unless rate && rate.to_d.between?(BigDecimal("0.02"), BigDecimal("0.05"))
            return [ money(0), "alíquota entre 2% e 5%", "Informe a alíquota da lei de #{city}." ]
          end

          return [ money(base * rate.to_d), "#{percent(rate)} · #{city}", place.legal_basis ]
        end

        [ money(base * place.iss_rate), "#{percent(place.iss_rate)} · #{place.city}", place.legal_basis ]
      end

      def inss_parts(base)
        extras = []
        wage = if base < MINIMUM_WAGE
          extras << "O mês fica abaixo de #{currency(MINIMUM_WAGE)}. O INSS de 20% usa o salário mínimo da Portaria Interministerial MPS/MF nº 13/2026."
          MINIMUM_WAGE
        elsif base > CONTRIBUTION_CEILING
          extras << "O INSS para no teto de #{currency(CONTRIBUTION_CEILING)}. A contribuição de 20% fica em #{currency(money(CONTRIBUTION_CEILING * INSS_RATE))}."
          CONTRIBUTION_CEILING
        else
          base
        end

        [ money(wage * INSS_RATE), "20% sobre #{currency(wage)}, entre o mínimo de #{currency(MINIMUM_WAGE)} e o teto de #{currency(CONTRIBUTION_CEILING)}.", extras ]
      end

      def income_tax(gross, inss_amount)
        return money(0) if gross <= IR_ZERO_UNTIL

        simplified = tax_from_table(gross - SIMPLIFIED_DEDUCTION)
        itemized = tax_from_table(gross - inss_amount)
        raw = [ simplified, itemized ].min
        reduction = gross > IR_REDUCTION_UNTIL ? money(0) : money(IR_REDUCTION_OFFSET - (IR_REDUCTION_FACTOR * gross))
        [ raw - reduction, money(0) ].max
      end

      def tax_from_table(base)
        base = money(base)
        return money(0) unless base.positive?

        bracket = BRACKETS.find { |item| item[:up_to].nil? || base <= item[:up_to] }
        [ money(base * bracket[:rate] - bracket[:deduction]), money(0) ].max
      end

      def legal_basis_for(place)
        return unless place
        return place.legal_basis if place.custom

        "#{place.legal_basis} #{Tax::Places::BASE_RULE}"
      end

      def line(key, label, amount, detail, included, note)
        Line.new(key:, label:, amount:, detail:, included:, note:)
      end

      def failure(message)
        Result.new(
          ok: false, message:, place_name: nil, legal_basis: nil, base_rule: Tax::Places::BASE_RULE,
          session_amount: @session_amount, quantity: @quantity, base_amount: money(0),
          patient_pays: money(0), per_session: money(0), keeps: money(0), added_total: money(0),
          lines: [], notes: []
        )
      end

      def decimal(value)
        BigDecimal(value.presence || 0)
      end

      def money(value)
        decimal(value).round(2, BigDecimal::ROUND_HALF_UP)
      end

      def percent(rate)
        format("%.2f", (rate.to_d * 100).round(2)).tr(".", ",") + "%"
      end

      def currency(value)
        whole, cents = format("%.2f", money(value)).split(".")
        "R$ #{whole.reverse.gsub(/(\d{3})(?=\d)/, '\\1.').reverse},#{cents}"
      end
  end
end
