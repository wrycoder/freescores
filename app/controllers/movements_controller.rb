class MovementsController < ApplicationController
  before_action :logged_in_user
  before_action :set_movement

  def move_up
    swap_with(neighbor_before)
    redirect_to work_path(@movement.work)
  end

  def move_down
    swap_with(neighbor_after)
    redirect_to work_path(@movement.work)
  end

  private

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

  def swap_with(other)
    return unless other

    Movement.transaction do
      current_pos = @movement.position
      @movement.update!(position: other.position)
      other.update!(position: current_pos)
    end
  end
end
