class ChecklistsController < ApplicationController
  def new
    @checklist = current_user.checklists.new
    @charge = nil
  end

  def create
    @checklist = current_user.checklists.new(checklist_params)
    if @checklist.save
      redirect_to @checklist, notice: "Checklist registrado."
    else
      @charge = @checklist.charge
      render :new, status: :unprocessable_entity
    end
  end

  def show
    @checklist = current_user.checklists.find(params[:id])
    @charge = @checklist.charge
  end

  def preview
    checklist = current_user.checklists.new(checklist_params)
    render json: charge_json(Tax::ChecklistCharge.call(checklist: checklist))
  end

  private
    def checklist_params
      source = params[:checklist]
      return {} unless source.respond_to?(:permit)

      source.permit(:place_code, :amount, :quantity, :iss_percent, *Checklist::QUESTIONS.keys)
    end

    def charge_json(result)
      {
        ok: result.ok,
        message: result.message,
        place_name: result.place_name,
        legal_basis: result.legal_basis,
        base_rule: result.base_rule,
        quantity: result.quantity,
        base_amount: decimal_s(result.base_amount),
        patient_pays: decimal_s(result.patient_pays),
        per_session: decimal_s(result.per_session),
        keeps: decimal_s(result.keeps),
        added_total: decimal_s(result.added_total),
        lines: result.lines.map { |line|
          {
            key: line.key,
            label: line.label,
            amount: decimal_s(line.amount),
            detail: line.detail,
            included: line.included,
            note: line.note
          }
        },
        notes: result.notes
      }
    end

    def decimal_s(value)
      format("%.2f", value.to_d)
    end
end
