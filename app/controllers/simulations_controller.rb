class SimulationsController < ApplicationController
  def index
    load_form
  end

  def create
    @simulation = Simulation.new(simulation_params)
    if @simulation.save
      redirect_to @simulation, notice: "Cálculo pronto. Confira o que o paciente paga e o que você recebe."
    else
      load_form
      render :index, status: :unprocessable_entity
    end
  end

  def show
    @simulation = Simulation.find(params[:id])
  end

  def destroy
    Simulation.find(params[:id]).destroy!
    redirect_to simulations_path, notice: "Cálculo apagado."
  end

  private
    def load_form
      @premises = TaxPremise.ordered
      @simulation ||= Simulation.new(
        period: "session",
        quantity: 1,
        pass_through: true,
        tax_premise: TaxPremise.current
      )
      @recent = Simulation.recent
    end

    def simulation_params
      params.require(:simulation).permit(
        :amount,
        :quantity,
        :period,
        :pass_through,
        :monthly_revenue,
        :tax_premise_id
      )
    end
end
