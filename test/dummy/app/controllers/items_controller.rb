class ItemsController < ApplicationController
  # GET /items/:id — raises Item::NotFoundError (slug derived from the class name)
  def show
    render json: Item.find(params[:id]).attributes
  end

  # POST /items — raises a validation problem carrying the errors extension
  def create
    item = Item.new(name: params[:name])
    if item.valid?
      render json: item.attributes.merge(id: 3), status: :created
    else
      raise ActionController::ProblemDetails::Error.from_model(item)
    end
  end
end
