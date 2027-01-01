class MovementsController < ApplicationController
  before_action :logged_in_user
  before_action :set_work, only: %i[new create]
  before_action :set_movement, only: %i[move_up move_down]

  def new
    @movement = @work.movements.build
  end

  def create
    @movement = @work.movements.build(movement_params)
    @movement.position ||= next_position

    if @movement.save
      redirect_to work_path(@work), notice: "Movement was successfully created."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def move_up
    swap_with(neighbor_before)
    redirect_to work_path(@movement.work)
  end

  def move_down
    swap_with(neighbor_after)
    redirect_to work_path(@movement.work)
  end

  private

  def set_work
    @work = Work.find(params[:work_id])
  end

  def set_movement
    @movement = Movement.find(params[:id])
  end

  def neighbor_before
    @movement.work.movements
             .where("position < ?", @movement.position)
             .order(position: :desc)
             .first
  end

  def neighbor_after
    @movement.work.movements
             .where("position > ?", @movement.position)
             .order(position: :asc)
             .first
  end

  def movement_params
    params.require(:movement).permit(:title, :position)
  end

  def next_position
    (@work.movements.maximum(:position) || 0) + 1
  end

  def swap_with(other)
    return unless other

    Movement.transaction do
      current_pos = @movement.position
      @movement.update!(position: other.position)
      other.update!(position: current_pos)
    end
  end
end
