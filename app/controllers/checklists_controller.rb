class ChecklistsController < ApplicationController
  def new
    @checklist = current_user.checklists.new
  end

  def create
    @checklist = current_user.checklists.new(checklist_params)
    if @checklist.save
      redirect_to @checklist, notice: "Checklist registrado."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def show
    @checklist = current_user.checklists.find(params[:id])
  end

  private
    def checklist_params
      params.require(:checklist).permit(*Checklist::QUESTIONS.keys)
    end
end
