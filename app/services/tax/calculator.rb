module Tax
  class Calculator
    Result = Data.define(
      :base_amount,
      :cbs_rate,
      :ibs_rate,
      :effective_rate,
      :cbs_amount,
      :ibs_amount,
      :tax_total,
      :patient_pays,
      :psychologist_keeps,
      :tax_without_reduction,
      :annual_revenue,
      :monthly_revenue,
      :nano_status
    )

    def self.call(...)
      new(...).call
    end

    def initialize(premise:, amount:, quantity:, period:, pass_through:, monthly_revenue: nil)
      @premise = premise
      @amount = decimal(amount)
      @quantity = Integer(quantity)
      @period = period.to_s
      @pass_through = ActiveModel::Type::Boolean.new.cast(pass_through)
      @monthly_revenue = monthly_revenue.present? ? decimal(monthly_revenue) : nil
    end

    def call
      raise ArgumentError, "Informe um valor maior que zero." unless @amount.positive?
      raise ArgumentError, "Informe ao menos uma sessão." unless @quantity.positive?
      raise ArgumentError, "Escolha sessão, mês ou ano." unless Simulation::PERIODS.key?(@period)

      base = money(@period == "session" ? @amount * @quantity : @amount)
      rates = effective_rates
      charges = @pass_through ? exclusive_tax(base, rates) : inclusive_tax(base, rates)
      revenue = revenue_estimate(base)

      Result.new(
        base_amount: base,
        cbs_rate: rates[:cbs],
        ibs_rate: rates[:ibs],
        effective_rate: rates[:effective],
        tax_without_reduction: charges[:without_reduction],
        annual_revenue: revenue[:annual],
        monthly_revenue: revenue[:monthly],
        nano_status: revenue[:nano_status],
        **charges.slice(:cbs_amount, :ibs_amount, :tax_total, :patient_pays, :psychologist_keeps)
      )
    end

    private
      def effective_rates
        factor = @premise.applies_reduction ? @premise.reduction_factor.to_d : BigDecimal("1")
        cbs = @premise.cbs_gross.to_d * factor
        ibs = @premise.ibs_gross.to_d * factor
        { cbs: cbs, ibs: ibs, effective: cbs + ibs }
      end

      def exclusive_tax(base, rates)
        cbs_amount = money(base * rates[:cbs])
        ibs_amount = money(base * rates[:ibs])
        tax_total = cbs_amount + ibs_amount

        {
          cbs_amount: cbs_amount,
          ibs_amount: ibs_amount,
          tax_total: tax_total,
          patient_pays: base + tax_total,
          psychologist_keeps: base,
          without_reduction: without_reduction(base, tax_total, inclusive: false)
        }
      end

      def inclusive_tax(base, rates)
        if rates[:effective].zero?
          return {
            cbs_amount: money(0),
            ibs_amount: money(0),
            tax_total: money(0),
            patient_pays: base,
            psychologist_keeps: base,
            without_reduction: money(0)
          }
        end

        keeps = money(base / (1 + rates[:effective]))
        tax_total = base - keeps
        cbs_amount = money(tax_total * rates[:cbs] / rates[:effective])

        {
          cbs_amount: cbs_amount,
          ibs_amount: tax_total - cbs_amount,
          tax_total: tax_total,
          patient_pays: base,
          psychologist_keeps: keeps,
          without_reduction: without_reduction(base, tax_total, inclusive: true)
        }
      end

      def without_reduction(base, tax_total, inclusive:)
        return tax_total unless @premise.applies_reduction

        full_rate = @premise.cbs_gross.to_d + @premise.ibs_gross.to_d
        if inclusive
          base - money(base / (1 + full_rate))
        else
          money(base * @premise.cbs_gross.to_d) + money(base * @premise.ibs_gross.to_d)
        end
      end

      def revenue_estimate(base)
        monthly = estimated_monthly(base)
        annual = estimated_annual(base, monthly)
        status = if annual.nil?
          "unknown"
        elsif annual <= @premise.nano_annual_limit.to_d
          "within"
        else
          "above"
        end

        { monthly: monthly, annual: annual, nano_status: status }
      end

      def estimated_monthly(base)
        return money(@monthly_revenue) if @monthly_revenue
        return base if @period == "month"
        return money(base / 12) if @period == "year"

        nil
      end

      def estimated_annual(base, monthly)
        return money(@monthly_revenue * 12) if @monthly_revenue
        return base if @period == "year"
        return money(monthly * 12) if monthly

        nil
      end

      def decimal(value)
        BigDecimal(value.to_s)
      end

      def money(value)
        decimal(value).round(2, BigDecimal::ROUND_HALF_UP)
      end
  end
end
