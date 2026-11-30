class ChecklistsController < ApplicationController
  def new
    @checklist = Checklist.new
  end

  def create
    @checklist = Checklist.new(checklist_params)
    if @checklist.save
      redirect_to @checklist, notice: "Checklist registrado."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def show
    @checklist = Checklist.find(params[:id])
  end

  private
    def checklist_params
      params.require(:checklist).permit(*Checklist::QUESTIONS.keys)
    end
end
